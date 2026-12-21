package net.play5d.game.bvn.ctrl.game_ctrls
{
   import flash.display.DisplayObject;
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.ctrl.*;
   import net.play5d.game.bvn.data.*;
   import net.play5d.game.bvn.fighter.*;
   import net.play5d.game.bvn.fighter.ctrler.*;
   import net.play5d.game.bvn.state.GameState;
   import net.play5d.game.bvn.ui.*;
   import net.play5d.game.bvn.Debugger;
   
   /**
    * 换人模式（TAG，GameMode 16/17）的换人控制器。
    *
    * 设计要点（改动前必读）：
    * 1. 只入队、不在 fighter 自己的 render 里换人。GameMainLogicCtrler 正在 while 遍历
    *    gameState.getGameSprites()，在遍历中 removeChild/addChild 会漏渲染或重复渲染，
    *    所以 FighterMcCtrler 只调 requestSwitch()，真正的增删由本类在 GameCtrl.render()
    *    的迭代之外执行。
    * 2. 离场用 GameCtrl.removeGameSprite(fighter,false)：FighterMain.destory(false) 是早退实现，
    *    角色只被摘出渲染列表与 team，不被销毁，之后还能原样换回来。后备角色不在 team.children 里
    *    ⇒ 不可被命中、不进 AImain 目标、不进镜头焦点。
    * 3. 共享池：在场地角色持有实时数值，换人时整池搬到接任者（HP/气/能量/换人槽）。
    * 4. 无敌计时在 FighterMain.renderAnimate() 里递减并每帧重新压制 isAllowBeHit ——
    *    控制器每帧都会改写那个旗标，外部只置一次没用。
    * 5. 空中换人复用鬼步那套时停（EffectCtrl.ghostStep/endGhostStep）：停世界 + 黑幕 + 蓝影 + 音效，
    *    冻结目标由 EffectCtrl 的 justRender 继续驱动，所以本类的帧计数必须挂在
    *    GameCtrl.render() 里 if(!_isRenderGame) 之前，否则冻结期间不 tick。
    */
   public class TagModeCtrler
   {
      
      private static var _i:TagModeCtrler;
      
      /** 待处理请求（teamId）。同一队同帧多次按键只算一次 */
      private static var _requests:Array = [];
      
      /** 是否处于一场换人模式对局中（防止非 TAG 模式误入队，跨局残留） */
      private static var _active:Boolean = false;
      
      /** 空中换人的时停剩余帧（按 FPS_GAME 计，0.4s） */
      private var _freezeFrame:int = 0;
      
      private var _freezeTarget:FighterMain;
      
      /** 各队是否禁用换人（后备角色不可用时） */
      private var _banned:Object = {};
      
      public function TagModeCtrler()
      {
         super();
      }
      
      public static function get I() : TagModeCtrler
      {
         if(!_i)
         {
            _i = new TagModeCtrler();
         }
         return _i;
      }
      
      /**
       * 由 FighterMcCtrler.render() 每帧调用：只把「本人所在队伍」的换人请求入队。
       * 真正能不能换由 render() 里的校验决定（状态/槽/气都可能让它被拒）。
       */
      public static function requestSwitch(param1:FighterMain) : void
      {
         if(!_active || !_i || !param1 || !param1.team)
         {
            return;
         }
         var _loc2_:int = param1.team.id;
         if(_requests.indexOf(_loc2_) == -1)
         {
            _requests.push(_loc2_);
         }
      }
      
      public function initlize() : void
      {
         _active = true;
         _requests.length = 0;
         this._freezeFrame = 0;
         this._freezeTarget = null;
         this._banned = {};
      }
      
      public function destory() : void
      {
         _active = false;
         _requests.length = 0;
         this.abortFreeze();
         this._banned = {};
      }
      
      /**
       * 换人模式：新一局开打前，把两队都换回「排定的 1 号」（排序在加载界面完成，
       * LoadingState 会按顺序写进 fighter1/2）。
       * 必须在 GameState.resetFight **之前**调用 —— resetFight 只处理 currentFighter，
       * 站位、血池、HUD 绑定都基于换回来之后的角色。
       */
      public function prepareRoundStart() : void
      {
         if(!_active)
         {
            return;
         }
         this.abortFreeze();
         _requests.length = 0;
         this.prepareRoundStarter(1,GameCtrl.I.gameRunData.p1FighterGroup);
         this.prepareRoundStarter(2,GameCtrl.I.gameRunData.p2FighterGroup);
      }
      
      private function prepareRoundStarter(param1:int, param2:GameRunFighterGroup) : void
      {
         if(!param2)
         {
            return;
         }
         var _loc3_:FighterMain = param2.fighter1;
         var _loc4_:FighterMain = param2.currentFighter;
         if(!_loc3_)
         {
            return;
         }
         if(_loc3_ == _loc4_)
         {
            _loc3_.isAlive = true;
            return;
         }
         if(Boolean(_loc4_))
         {
            GameCtrl.I.removeGameSprite(_loc4_,false);
         }
         param2.currentFighter = _loc3_;
         _loc3_.isAlive = true;
         if(!GameCtrl.I.addFighter(_loc3_,param1))
         {
            param2.currentFighter = _loc4_;
            Debugger.log("[TAG] 回先发失败 team=" + param1);
            return;
         }
         Debugger.log("[TAG] 回合开始回先发 team=" + param1 + " id=" + (_loc3_.data ? _loc3_.data.id : "?"));
      }
      
      /**
       * 开局预初始化双方的后备角色。
       *
       * 必须在 GameState.initFight（→ GameLogic.resetTagTeamHP）之前跑：
       * 共享血池的上限 = 两人**各自默认最大血**之和，而 customHpMax 是角色 SWF 在
       * initFighter 阶段写进来的，没初始化就读不到（只能拿到 0 或 1000 的兜底值）。
       * 预初始化只建控制器，不进 gameState ⇒ 不上场、不渲染、不可被命中。
       */
      public function prepareReserves() : void
      {
         this.prepareReserve(1,GameCtrl.I.gameRunData.p1FighterGroup);
         this.prepareReserve(2,GameCtrl.I.gameRunData.p2FighterGroup);
      }
      
      private function prepareReserve(param1:int, param2:GameRunFighterGroup) : void
      {
         if(!param2)
         {
            this._banned[param1] = true;
            return;
         }
         var _loc3_:FighterMain = this.partnerOf(param2,param2.currentFighter);
         if(!_loc3_)
         {
            this._banned[param1] = true;
            Debugger.log("[TAG] 没有后备角色 team=" + param1);
            return;
         }
         // ===== 2026-10-30 探针（默认关闭，Debugger.DIAG_TAG 打开才输出）=====
         // 目的：钉死「#1009 at _4_fla::人物全动作_1/frame1()，栈底是本方法」的因果。
         // 已知矛盾：日志里 catch 分支从未打印过"后备初始化异常"，但栈确实指向这里 ——
         // 需要 begin/end 状态 + 异常栈 + MC 是否自挂 ENTER_FRAME 三组证据。
         var _probeId:String = _loc3_.data ? _loc3_.data.id : "?";
         if(Debugger.DIAG_TAG)
         {
            Debugger.log("[TAG][PROBE] reserve begin team=" + param1 + " id=" + _probeId);
         }
         try
         {
            _loc3_.initlize();
         }
         catch(e:Error)
         {
            this._banned[param1] = true;
            Debugger.log("[TAG][PROBE] reserve THROW team=" + param1 + " id=" + _probeId + " errorID=" + e.errorID + " msg=" + e.message + " stack=" + e.getStackTrace());
            return;
         }
         if(Debugger.DIAG_TAG)
         {
            Debugger.log("[TAG][PROBE] reserve end team=" + param1 + " id=" + _probeId + " ctrler=" + (Boolean(_loc3_.getCtrler()) ? 1 : 0) + " mcCtrl=" + (Boolean(_loc3_.getCtrler()) && Boolean(_loc3_.getCtrler().getMcCtrl()) ? 1 : 0) + " initFailed=" + _loc3_.initFailed);
            try
            {
               var _probeDisp:DisplayObject = _loc3_.getDisplay();
               Debugger.log("[TAG][PROBE] reserve mc hasEnterFrame=" + (Boolean(_probeDisp) ? _probeDisp.hasEventListener("enterFrame") : "noDisplay"));
            }
            catch(eProbe:Error)
            {
               Debugger.log("[TAG][PROBE] reserve mc probe failed :" + eProbe);
            }
         }
         if(_loc3_.initFailed)
         {
            this._banned[param1] = true;
            Debugger.log("[TAG] 后备角色不可用 team=" + param1 + " id=" + (_loc3_.data ? _loc3_.data.id : "?"));
            return;
         }
         Debugger.log("[TAG] 后备就绪 team=" + param1 + " id=" + (_loc3_.data ? _loc3_.data.id : "?"));
      }
      
      /** 由 GameCtrl.render() 每帧调用（放在 if(!_isRenderGame) 之前，时停期间也要 tick） */
      public function render() : void
      {
         if(!_active)
         {
            return;
         }
         if(Boolean(this._freezeTarget))
         {
            this.tickFreeze();
            return;
         }
         if(_requests.length == 0)
         {
            return;
         }
         var _loc1_:Array = _requests.slice();
         _requests.length = 0;
         var _loc2_:int = 0;
         while(_loc2_ < _loc1_.length)
         {
            this.trySwitch(int(_loc1_[_loc2_]));
            _loc2_++;
         }
      }
      
      private function trySwitch(param1:int) : void
      {
         var _loc2_:GameRunFighterGroup = this.groupOf(param1);
         if(!_loc2_)
         {
            return;
         }
         var _loc3_:FighterMain = _loc2_.currentFighter;
         if(!_loc3_)
         {
            return;
         }
         var _loc4_:FighterMain = this.partnerOf(_loc2_,_loc3_);
         if(!_loc4_)
         {
            return;
         }
         var _loc5_:String = this.checkSwitchable(param1,_loc3_);
         if(_loc5_ != null)
         {
            // 连按辅助键时每次都会走到这里，属噪声，默认只在 DIAG_TAG 下输出
            if(Debugger.DIAG_TAG)
            {
               Debugger.log("[TAG] rejected team=" + param1 + " reason=" + _loc5_);
            }
            return;
         }
         this.doSwitch(param1,_loc2_,_loc3_,_loc4_);
      }
      
      /** 返回 null 表示可换；否则返回被拒原因（只用于日志） */
      private function checkSwitchable(param1:int, param2:FighterMain) : String
      {
         if(Boolean(this._banned[param1]))
         {
            return "banned";
         }
         if(!param2.isAlive || param2.isDestoryed())
         {
            return "dead";
         }
         if(param2.fzqi < param2.fzqiMax)
         {
            return "fzqi";
         }
         var _loc3_:int = param2.actionState;
         if(FighterActionState.isHurting(_loc3_) || _loc3_ == FighterActionState.DEAD || _loc3_ == FighterActionState.WAN_KAI_ING || _loc3_ == FighterActionState.KAI_CHANG || _loc3_ == FighterActionState.WIN || _loc3_ == FighterActionState.LOSE)
         {
            return "state:" + _loc3_;
         }
         if(!Boolean(param2.isInAir) && _loc3_ != FighterActionState.NORNAL)
         {
            return "state:" + _loc3_;
         }
         if(Boolean(param2.isInAir) && param2.qi < GameConfig.TAG_AIR_SWITCH_QI)
         {
            return "qi";
         }
         return null;
      }
      
      private function doSwitch(param1:int, param2:GameRunFighterGroup, param3:FighterMain, param4:FighterMain) : void
      {
         var _loc5_:Boolean = Boolean(param3.isInAir);
         var _loc6_:Number = param3.x;
         var _loc7_:Number = param3.y;
         var _loc8_:int = param3.direct;
         var _loc9_:Number = param3.getVecX();
         var _loc10_:Number = param3.getVecY();
         var _loc11_:String = param3.data ? param3.data.id : "?";
         var _loc12_:String = param4.data ? param4.data.id : "?";
         param3.fzqi = 0;
         if(_loc5_)
         {
            param3.useQi(GameConfig.TAG_AIR_SWITCH_QI);
         }
         GameCtrl.I.removeGameSprite(param3,false);
         param2.currentFighter = param4;
         this.copySharedPool(param3,param4);
         if(!GameCtrl.I.addFighter(param4,param1))
         {
            param2.currentFighter = param3;
            GameCtrl.I.addFighter(param3,param1);
            Debugger.log("[TAG] switch FAILED，已回滚 team=" + param1);
            return;
         }
         // 角色包脏帧脚本很常见（idle() 内部 gotoAndFrame 会执行包内脚本），抛出会把整条
         // GameCtrl.render() 链打断（GameRender 没有 try）。换人本体（摘人/加人/共享池）此时已完成，
         // 这里只兜住后续的摆位 / 无敌 / 表现，记日志但不中断对局。
         try
         {
            param4.idle();
            param4.x = _loc6_;
            param4.y = _loc7_;
            param4.direct = _loc8_;
            param4.updatePosition();
            if(_loc5_)
            {
               // 空中换人：不继承「上升」惯性，否则新角色会接着原角色的上升速度继续往上飘
               // （用户 2026-10-30 反馈）。向上分量按 TAG_AIR_SWITCH_UP_KEEP 衰减，
               // 再叠一层 Y 轴阻力，让时停的 0.4 秒里明显"沉"下来。
               var _locVy:Number = _loc10_;
               if(_locVy < 0)
               {
                  _locVy *= GameConfig.TAG_AIR_SWITCH_UP_KEEP;
               }
               param4.setInAir(true);
               param4.setVelocity(_loc9_,_locVy);
               // 必须在 setVelocity 之后设置：它内部会把 damping 清 0
               param4.setDamping(0,GameConfig.TAG_AIR_SWITCH_Y_DAMPING);
            }
            else
            {
               param4.setInAir(false);
               param4.setVelocity(0,0);
               param4.setVec2(0,0);
            }
            param4.startTagInvincible(Math.round(GameConfig.TAG_INVINCIBLE_SECONDS * GameConfig.FPS_ANIMATE));
         }
         catch(eSwitch:Error)
         {
            Debugger.log("[TAG] switch 后续异常（已忽略，换人本体已完成） team=" + param1 + " :" + eSwitch);
         }
         this.refreshHUD();
         this.updateCameraFocus();
         if(_loc5_)
         {
            this.startFreeze(param4);
         }
         else
         {
            EffectCtrl.I.doEffectById(Boolean(param3.data) && param3.data.comicType == 1 ? "fz_naruto" : "fz_bleach",_loc6_,_loc7_);
         }
         Debugger.log("[TAG] switch team=" + param1 + " mode=" + (_loc5_ ? "air" : "ground") + " from=" + _loc11_ + " to=" + _loc12_ + " hp=" + Math.round(param4.hp) + "/" + Math.round(param4.hpMax) + " qi=" + Math.round(param4.qi) + " fzqi=0");
      }
      
      private function startFreeze(param1:FighterMain) : void
      {
         var _loc2_:FighterCtrler = param1.getCtrler();
         if(!_loc2_ || !_loc2_.getEffectCtrl())
         {
            return;
         }
         this._freezeTarget = param1;
         this._freezeFrame = Math.round(GameConfig.TAG_FREEZE_SECONDS * GameConfig.FPS_GAME);
         // 冻结期间封掉控制器输入：justRender 每帧仍会调目标 render()，不封的话按着上/跳就会持续起跳
         if(Boolean(_loc2_.getMcCtrl()))
         {
            _loc2_.getMcCtrl().setTagFreeze(true);
         }
         _loc2_.getEffectCtrl().ghostStep();
         Debugger.log("[TAG] freeze start frames=" + this._freezeFrame);
      }
      
      private function tickFreeze() : void
      {
         if(this._freezeFrame > 0)
         {
            --this._freezeFrame;
         }
         if(this._freezeFrame > 0)
         {
            return;
         }
         var _loc1_:FighterMain = this._freezeTarget;
         this._freezeTarget = null;
         this._freezeFrame = 0;
         this.releaseFreeze(_loc1_);
         this.updateCameraFocus();
         Debugger.log("[TAG] freeze end");
      }
      
      /**
       * 解除一次冻结的全部副作用：控制器解封 → 结束鬼步演出 → 清掉临时 Y 阻力。
       * tickFreeze 正常收尾、abortFreeze 兜底、destory 清理都走这里，保证不会留下「永久封输入」。
       */
      private function releaseFreeze(param1:FighterMain) : void
      {
         if(!Boolean(param1))
         {
            return;
         }
         try
         {
            if(Boolean(param1.getCtrler()) && Boolean(param1.getCtrler().getMcCtrl()))
            {
               param1.getCtrler().getMcCtrl().setTagFreeze(false);
            }
         }
         catch(eFree:Error)
         {
         }
         try
         {
            if(Boolean(param1.getCtrler()) && Boolean(param1.getCtrler().getEffectCtrl()))
            {
               param1.getCtrler().getEffectCtrl().endGhostStep();
            }
         }
         catch(eGhost:Error)
         {
         }
         try
         {
            param1.setDamping(0,0);
         }
         catch(eDamp:Error)
         {
         }
      }
      
      /** 兜底：任何异常/回合切换路径都能把冻结状态收干净 */
      private function abortFreeze() : void
      {
         if(!Boolean(this._freezeTarget))
         {
            this._freezeFrame = 0;
            return;
         }
         var _loc1_:FighterMain = this._freezeTarget;
         this._freezeTarget = null;
         this._freezeFrame = 0;
         this.releaseFreeze(_loc1_);
         Debugger.log("[TAG] freeze aborted");
      }
      
      private function copySharedPool(param1:FighterMain, param2:FighterMain) : void
      {
         param2.hp = param1.hp;
         param2.hpMax = param1.hpMax;
         param2.qi = param1.qi;
         param2.energy = param1.energy;
         param2.energyMax = param1.energyMax;
         param2.energyOverLoad = param1.energyOverLoad;
         param2.fzqi = param1.fzqi;
         param2.isAlive = true;
      }
      
      /** 重绑 HUD（血条/能量/气条/头像）：换人后与每局重置后都要调一次 */
      public function refreshHUD() : void
      {
         if(!Boolean(GameUI.I))
         {
            return;
         }
         var _loc1_:GameRunFighterGroup = GameCtrl.I.gameRunData.p1FighterGroup;
         var _loc2_:GameRunFighterGroup = GameCtrl.I.gameRunData.p2FighterGroup;
         GameUI.I.refreshTagGroup(_loc1_,_loc2_,this.partnerData(_loc1_),this.partnerData(_loc2_));
      }
      
      private function partnerData(param1:GameRunFighterGroup) : FighterVO
      {
         if(!param1)
         {
            return null;
         }
         var _loc2_:FighterMain = this.partnerOf(param1,param1.currentFighter);
         return _loc2_ ? _loc2_.data : null;
      }
      
      private function updateCameraFocus() : void
      {
         var _loc1_:GameState = GameCtrl.I.gameState;
         if(!_loc1_)
         {
            return;
         }
         var _loc2_:Array = [];
         var _loc3_:FighterMain = GameCtrl.I.gameRunData.p1FighterGroup.currentFighter;
         var _loc4_:FighterMain = GameCtrl.I.gameRunData.p2FighterGroup.currentFighter;
         if(Boolean(_loc3_) && Boolean(_loc3_.getDisplay()))
         {
            _loc2_.push(_loc3_.getDisplay());
         }
         if(Boolean(_loc4_) && Boolean(_loc4_.getDisplay()))
         {
            _loc2_.push(_loc4_.getDisplay());
         }
         _loc1_.updateCameraFocus(_loc2_);
      }
      
      private function groupOf(param1:int) : GameRunFighterGroup
      {
         return param1 == 1 ? GameCtrl.I.gameRunData.p1FighterGroup : GameCtrl.I.gameRunData.p2FighterGroup;
      }
      
      /**
       * 取另一名角色（fighter1 ↔ fighter2）。
       * 刻意不复用 GameRunFighterGroup.getNextFighter()：那是 3v3 的 1→2→3 顺序接力语义。
       */
      private function partnerOf(param1:GameRunFighterGroup, param2:FighterMain) : FighterMain
      {
         if(!param1 || !param2)
         {
            return null;
         }
         if(param2 == param1.fighter1)
         {
            return param1.fighter2;
         }
         if(param2 == param1.fighter2)
         {
            return param1.fighter1;
         }
         return null;
      }
   }
}
