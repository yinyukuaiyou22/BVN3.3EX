package net.play5d.game.bvn.ctrl.game_ctrls
{
   import flash.events.*;
   import flash.geom.*;
   import flash.utils.getTimer;
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.ctrl.*;
   import net.play5d.game.bvn.data.*;
   import net.play5d.game.bvn.events.*;
   import net.play5d.game.bvn.fighter.*;
   import net.play5d.game.bvn.fighter.ctrler.*;
   import net.play5d.game.bvn.input.*;
   import net.play5d.game.bvn.interfaces.*;
   import net.play5d.game.bvn.views.filter.FilterProxyManager;
   import net.play5d.game.bvn.map.MapMain;
   import net.play5d.game.bvn.state.GameState;
   import net.play5d.game.bvn.ui.*;
import net.play5d.game.bvn.utils.*;
 import net.play5d.game.bvn.Debugger;
 import net.play5d.game.bvn.mob.GameInterfaceManager;
   
   public class GameCtrl
   {
      
      private static var _i:GameCtrl;
      
      public var gameState:GameState;
      
      public const gameRunData:GameRunDataVO = new GameRunDataVO();
      
      public var actionEnable:Boolean = false;
      
      public var autoStartAble:Boolean = true;
      
      public var autoEndRoundAble:Boolean = true;
      
      private var _teamMap:TeamMap = new TeamMap();
      
      private var _startCtrl:GameStartCtrl;
      
      private var _fighterEventCtrl:FighterEventCtrl;
      
      private var _trainingCtrl:TrainingCtrler;
      
      private var _mainLogicCtrl:GameMainLogicCtrler;
      
      private var _endCtrl:GameEndCtrl;
      
      /** 换人模式(TAG)控制器，只在模式 16/17 下创建 */
      private var _tagCtrl:TagModeCtrler;
      
      private var _isRenderGame:Boolean = true;
      
      private var _isPauseGame:Boolean;
      
      private var _gameRunning:Boolean;
      
      private var _renderTimeFrame:int;
      
      private var _renderAnimateGap:int = 0;
      
      private var _renderAnimateFrame:int = 0;
      
      public var fightFinished:Boolean;
      
      /** 全局渲染帧号（拼招裁决的时序基准）：GameCtrl.render() 每跑一帧 +1 */
      public var renderFrame:uint = 0;
        // 局内重开：重置过程中的全局输入防护标志（移植自3.7重开流程）
        public var isResetting:Boolean = false;
      
      private var _gameStartAndPause:Boolean;
      
      public function GameCtrl()
      {
         super();
      }
      
      public static function get I() : GameCtrl
      {
         if(!_i)
         {
            _i = new GameCtrl();
         }
         return _i;
      }
      
      public function getAttacker(param1:String, param2:int) : FighterAttacker
      {
         return this._fighterEventCtrl.getAttacker(param1,param2);
      }
      
      /** 2026-12-03：强制收招时清掉该角色的全部攻击体（wall/bj 等持久 beHit 源）。 */
      public function removeAttackersOf(param1:Object) : void
      {
         if(this._fighterEventCtrl != null)
         {
            this._fighterEventCtrl.removeAttackersOf(param1);
         }
      }

      public function setRenderHit(param1:Boolean) : void
      {
         if(Boolean(this._mainLogicCtrl))
         {
            this._mainLogicCtrl.renderHit = param1;
         }
      }
      
      public function initlize(param1:GameState) : void
      {
         this.gameState = param1;
         this._isPauseGame = false;
         this._isRenderGame = true;
         this._gameRunning = true;
         this._gameStartAndPause = false;
         this._fighterEventCtrl = new FighterEventCtrl();
         this._fighterEventCtrl.initlize();
         this._renderAnimateGap = Math.ceil(GameConfig.FPS_GAME / 30) - 1;
         // 换人模式控制器每局重建（buildGame 里按模式创建）
         this._tagCtrl = null;
         KeyBoarder.focus();
      }
      
      private function renderPause() : void
      {
         if(Boolean(this._startCtrl) || Boolean(this._endCtrl))
         {
            if(Boolean(GameInputer.back(1)) || Boolean(GameInputer.select("MENU",1)))
            {
               if(Boolean(this._startCtrl))
               {
                  this._startCtrl.skip();
               }
               if(Boolean(this._endCtrl))
               {
                  this._endCtrl.skip();
               }
            }
            return;
         }
         if(GameInputer.back(1))
         {
            if(this._isPauseGame)
            {
               this.resume(true);
            }
            else
            {
               this.pause(true);
            }
         }
      }
      
      public function destory() : void
      {
         GameRender.remove(this.render);
         GameLogic.clear();
         GameInputer.clearInput();
         if(Boolean(this._fighterEventCtrl))
         {
            this._fighterEventCtrl.destory();
            this._fighterEventCtrl = null;
         }
         if(Boolean(this._mainLogicCtrl))
         {
            this._mainLogicCtrl.destory();
            this._mainLogicCtrl = null;
         }
         if(Boolean(this._trainingCtrl))
         {
            this._trainingCtrl.destory();
            this._trainingCtrl = null;
         }
         if(Boolean(this._startCtrl))
         {
            this._startCtrl.destory();
            this._startCtrl = null;
         }
         if(Boolean(this._endCtrl))
         {
            this._endCtrl.destory();
            this._endCtrl = null;
         }
         // 换人模式：必须在 gameState 置空、角色销毁之前收尾（时停没结束的话要 resume）
         if(Boolean(this._tagCtrl))
         {
            this._tagCtrl.destory();
            this._tagCtrl = null;
         }
         if(Boolean(this.gameState))
         {
            this.gameState = null;
         }
         this.gameRunData.p1FighterGroup.destoryFighters(this.gameRunData.continueLoser);
         this.gameRunData.p2FighterGroup.destoryFighters(null);
         if(this.gameRunData.continueLoser == null)
         {
            this.gameRunData.clear();
            GameLoader.dispose();
         }
         this._gameRunning = false;
      }
      
      public function getEnemyTeam(param1:IGameSprite) : TeamVO
      {
         if(Boolean(param1.team))
         {
            switch(int(param1.team.id) - 1)
            {
               case 0:
                  return this._teamMap.getTeam(2);
               case 1:
                  return this._teamMap.getTeam(1);
            }
         }
         return null;
      }
      
      /**
       * 把 sprite 加入战斗。
       * param1 = 队伍 id；**<= 0 表示「无队伍」**（只进 gameState 渲染列表，不挂 team）——
       * 唯一来源是 EffectCtrl.startFilter() 的滤镜/辉光视图，它们本来就不属于任何阵营。
       * 2026-10-30：以前这种调用会走 getTeam(0)→null 并打 "team is null!" 警告，
       * 属于「第二种调用形态没被建模」，不是异常，故显式建模后直接返回。
       */
      public function addGameSprite(param1:int, param2:IGameSprite, param3:int = -1) : void
      {
         var _loc4_:TeamVO = null;
         if(param3 != -1)
         {
            this.gameState.addGameSpriteAt(param2,param3);
         }
         else
         {
            this.gameState.addGameSprite(param2);
         }
         if(param1 <= 0)
         {
            return;
         }
         _loc4_ = this._teamMap.getTeam(param1);
         if(Boolean(_loc4_))
         {
            param2.team = _loc4_;
            _loc4_.addChild(param2);
            if(param2 is FighterMain)
            {
               (param2 as FighterMain).targetTeams = this._teamMap.getOtherTeams(param1);
            }
         }
         else
         {
            Debugger.log("GameCtrl.addGameSprite :: team is null!");
         }
      }
      
      public function removeGameSprite(param1:IGameSprite, param2:Boolean = false) : void
      {
         // 2026-10-21：移出渲染列表前先解金身。
         // destory(false) 是早退实现（FighterMain.destory:113 直接 return），既不清映 GlowFilter 也不复位
         // 灵爆计数器；换人流程正是先 removeGameSprite(...,false)。辉光的 BitmapFilterView 是独立 sprite，
         // 不在这里解掉就会留下一尊永久黄色残像。
         if(param1 is FighterMain)
         {
            // 2026-10-30：残影必须在这里显式收掉。
            // EffectCtrl._shadowEffects 以**显示对象**为 key，ShadowEffectView.render() 每帧从目标重绘并淡出，
            // 只有 endShadow()（置 stopShadow）才会自删。角色一旦被移出渲染列表，视图仍在按帧重绘离场者的
            // 最后一帧 —— 表现就是「换人 / 3v3 接力 / KO 之后残影永远不消失」。
            // 金身辉光由下面的 resetExplodeState() → setSteelBody(false) 负责，这里不重复。
            var _fxFighter:FighterMain = param1 as FighterMain;
            if(Boolean(_fxFighter.getCtrler()) && Boolean(_fxFighter.getCtrler().getEffectCtrl()))
            {
               try
               {
                  _fxFighter.getCtrler().getEffectCtrl().endShadow();
                  _fxFighter.getCtrler().getEffectCtrl().endGhostStep();
               }
               catch(eFx:Error)
               {
                  Debugger.warn("[FX] 离场清特效失败：" + eFx);
               }
            }
            _fxFighter.resetExplodeState();
            _fxFighter.resetClashState();
         }
         // 2026-10-23：先释放该角色子树上的滤镜代理，晚一步树就摘走了
         try
         {
            FilterProxyManager.I.releaseSubtree(param1.getDisplay());
         }
         catch(fpErr:Error)
         {
            Debugger.warn("[FPROXY] releaseSubtree 失败：" + fpErr);
         }
         this.gameState.removeGameSprite(param1);
         var _loc3_:TeamVO = param1.team;
         if(Boolean(_loc3_))
         {
            _loc3_.removeChild(param1);
         }
         param1.destory(param2);
      }
      
      public function startGame() : void
      {
         if(!this.autoStartAble)
         {
            return;
         }
         this.fightFinished = false;
         this.doStartGame();
      }
      
      public function doStartGame() : void
      {
         this._isPauseGame = false;
         GameInputer.enabled = true;
         this.gameRunData.reset();
         this.initTeam();
         if(!this.buildGame())
         {
            // 2026-10-21：开局失败（角色/地图缺失、角色包不可用）不再抛异常打断转场，
            // 直接回菜单——原来会变成黑屏，且转场回调每帧重试、同一个错误刷屏。
            Debugger.log("[GameCtrl] 开局失败，返回菜单");
            MainGame.I.goMenu();
            return;
         }
         GameEvent.dispatchEvent("GAME_START");
         GameRender.add(this.render);
      }
      
      private function buildGame() : Boolean
      {
         var _loc1_:* = null;
         var _loc2_:FighterMain = this.gameRunData.p1FighterGroup.currentFighter;
         var _loc3_:FighterMain = this.gameRunData.p2FighterGroup.currentFighter;
         if(GameMode.currentMode == 40)
         {
            this._trainingCtrl = new TrainingCtrler();
            this._trainingCtrl.initlize([_loc2_,_loc3_]);
            this.gameRunData.gameTimeMax = -1;
         }
         var _loc4_:MapMain = this.gameRunData.map;
         if(!_loc2_ || !_loc3_ || !_loc4_)
         {
            // 2026-10-21：原来是 throw new Error("创建游戏失败")。
            // 它会一路穿过 startGame/goGame 抛到 TransUI 的转场回调里，把整个转场打断成黑屏，
            // 还看不到到底哪个是 null。改成「点名 + 安全退出」，让下一份日志直接定位上游。
            Debugger.log("[GameCtrl] buildGame ABORT — p1.currentFighter=" + (_loc2_ ? "ok" : "null") + " p2.currentFighter=" + (_loc3_ ? "ok" : "null") + " map=" + (_loc4_ ? "ok" : "null"));
            return false;
         }
         if(_loc2_.data.id == _loc3_.data.id)
         {
            _loc1_ = new ColorTransform();
            _loc1_.greenOffset = -85;
            _loc3_.colorTransform = _loc1_;
         }
         else
         {
            _loc3_.colorTransform = null;
         }
         if (!this.addFighter(_loc2_,1) || !this.addFighter(_loc3_,2)) return false;
         // 2v2/1v2：额外 fighter 同时上场（出生点由 GameState.initFight 设置）
         if (GameMode.isDuoMode()) {
            var _p1f2:FighterMain = this.gameRunData.p1FighterGroup.fighter2;
            var _p2f2:FighterMain = this.gameRunData.p2FighterGroup.fighter2;
            if (_p1f2) { if (!this.addFighter(_p1f2, 1)) return false; }
            if (_p2f2) { if (!this.addFighter(_p2f2, 2)) return false; }
         } else if (GameMode.is1v2Mode()) {
            var _p2f2_1v2:FighterMain = this.gameRunData.p2FighterGroup.fighter2;
            if (_p2f2_1v2) { if (!this.addFighter(_p2f2_1v2, 2)) return false; }
         }
         // 换人模式(TAG)：只在场的两人已上场，后备角色在这里「预初始化」（不进场、不渲染），
         // 必须在 initFight → resetTagTeamHP 之前完成，否则读不到角色的 customHpMax。
         if (GameMode.isTagMode()) {
            this._tagCtrl = TagModeCtrler.I;
            this._tagCtrl.initlize();
            this._tagCtrl.prepareReserves();
         }
         _loc4_.initlize();
         this.gameState.initFight(this.gameRunData.p1FighterGroup,this.gameRunData.p2FighterGroup,_loc4_);
         GameLogic.initGameLogic(_loc4_,this.gameState.camera);
         this._mainLogicCtrl = new GameMainLogicCtrler();
         this._mainLogicCtrl.initlize(this.gameState,this._teamMap,_loc4_);
         if(GameMode.currentMode == 40 && !TrainingCtrler.SAY_INTRO)
         {
            // 训练模式跳过开场动画，直接开打
            this.actionEnable = true;
            GameUI.I.fadIn();
            SoundCtrl.I.playFightBGM("map");
         }
         else
         {
            // 正常模式 / 训练中手动开启开场 → 播放开场动画
            this._startCtrl = new GameStartCtrl(this.gameState);
            this.actionEnable = false;
            this._startCtrl.start1v1(_loc2_,_loc3_);
         }
         GameInterface.instance.afterBuildGame();
         return true;
      }
      
      /** 把一个已加载的角色加入战斗（换人模式会在对局中调用它来换人上场） */
      public function addFighter(param1:FighterMain, param2:int) : Boolean
      {
         var _loc3_:* = null;
         if(!param1)
         {
            return false;
         }
         switch(int(param2) - 1)
         {
            case 0:
               if(GameMode.isWatch(false))
               {
                  _loc3_ = new FighterAICtrl();
                  (_loc3_ as FighterAICtrl).AILevel = MessionModel.I.AI_LEVEL;
                  (_loc3_ as FighterAICtrl).fighter = param1;
                  break;
               }
               _loc3_ = new FighterKeyCtrl();
               (_loc3_ as FighterKeyCtrl).inputType = "P1";
               (_loc3_ as FighterKeyCtrl).classicMode = GameData.I.config.keyInputMode == 1;
               break;
            case 1:
               if(Boolean(GameMode.isVsCPU(false)) || Boolean(GameMode.isWatch(false)) || Boolean(GameMode.isAcrade()))
               {
                  _loc3_ = new FighterAICtrl();
                  (_loc3_ as FighterAICtrl).AILevel = MessionModel.I.AI_LEVEL;
                  (_loc3_ as FighterAICtrl).fighter = param1;
                  break;
               }
               _loc3_ = new FighterKeyCtrl();
               (_loc3_ as FighterKeyCtrl).inputType = "P2";
               (_loc3_ as FighterKeyCtrl).classicMode = GameData.I.config.keyInputMode == 1;
         }
         param1.initlize();
         if(param1.initFailed)
         {
			Debugger.log("[GameCtrl] addFighter FAILED — 此角色不可用: " + param1.data.id);
         GameUI.confrim("此角色暂时不可用","该角色文件异常，无法作为人物加载，请选择其他角色。",MainGame.I.goMenu);
			return false;
         }
			param1.setActionCtrl(_loc3_);
			this.addGameSprite(param2,param1);
			return true;
      }
      
      private function removeFighter(param1:FighterMain) : void
      {
         if(!param1)
         {
            return;
         }
         this.removeGameSprite(param1);
      }
      
      public function startNextRound() : void
      {
         this.doBuildNextRound(GameMode.isTeamMode());
      }
      
      private function buildNextRound(param1:Boolean) : void
      {
         this.doBuildNextRound(param1);
      }
      
      private function doBuildNextRound(param1:Boolean) : void
      {
         // 训练模式跳过所有跨轮开场
         if(GameMode.currentMode == 40 && !TrainingCtrler.SAY_INTRO)
         {
            this.actionEnable = true;
            return;
         }
         var _loc2_:* = 0;
         // 换人模式：新一局先回「排定的 1 号」，再 resetFight —— resetFight 只处理 currentFighter，
         // 站位/血池/HUD 绑定都基于换回来之后的角色。
         if(GameMode.isTagMode() && Boolean(this._tagCtrl))
         {
            this._tagCtrl.prepareRoundStart();
         }
         this.gameState.resetFight(this.gameRunData.p1FighterGroup,this.gameRunData.p2FighterGroup);
         this._startCtrl = new GameStartCtrl(this.gameState);
         if(param1)
         {
            if(Boolean(this.gameRunData.lastWinner))
            {
               this.gameRunData.lastWinner.hp = this.gameRunData.lastWinnerHp;
            }
            _loc2_ = -1;
            if(Boolean(this.gameRunData.lastWinnerTeam))
            {
               _loc2_ = this.gameRunData.lastWinnerTeam.id == 1 ? 2 : 1;
            }
            this._startCtrl.start1v1(this.gameRunData.p1FighterGroup.currentFighter,this.gameRunData.p2FighterGroup.currentFighter,_loc2_);
         }
         else
         {
            this._startCtrl.startNextRound();
         }
         this.gameRunData.isDrawGame = false;
         GameEvent.dispatchEvent("ROUND_START");
      }
      
      public function fightFinish() : void
      {
         this.fightFinished = true;
         if(GameMode.isAcrade())
         {
            if(this.gameRunData.lastWinnerTeam.id == 1)
            {
               if(MessionModel.I.missionAllComplete())
               {
                  Debugger.log("通关！");
                  MainGame.I.goCongratulations();
               }
               else
               {
                  Debugger.log("下一关");
                  GameData.I.winnerId = this.gameRunData.p1FighterGroup.currentFighter.data.id;
                  MainGame.I.goWinner();
               }
            }
            else
            {
               Debugger.log("跳转是否继续");
               this.gameRunData.continueLoser = this.gameRunData.p1FighterGroup.currentFighter;
               MainGame.I.goContinue();
            }
         }
         if(Boolean(GameMode.isVsCPU()) || Boolean(GameMode.isVsPeople()))
         {
            Debugger.log("返回选人");
            GameEvent.dispatchEvent("GAME_END");
            MainGame.I.goSelect();
         }
      }
      
      private function initTeam() : void
      {
         var _loc1_:* = undefined;
         this._teamMap.clear();
         var _loc2_:Array = GameMode.getTeams();
         for each(_loc1_ in _loc2_)
         {
            this._teamMap.add(new TeamVO(_loc1_.id,_loc1_.name));
         }
      }
      
      public function pause(param1:Boolean = false) : void
      {
         if(!this._gameRunning)
         {
            return;
         }
         if(param1 && !this._isPauseGame)
         {
            if(Boolean(this._startCtrl) || Boolean(this._endCtrl))
            {
               this._gameStartAndPause = true;
               return;
            }
            // 2026-10-21：GameUI.getUI() 在 initFight 之前是 null（加载阶段切后台就会走到这里）。
            // 原实现直接解引用 -> #1009，且此时 _isPauseGame 已置 true、暂停对话框又没建出来，
            // 回前台后没人能调 resume(true) -> 永久黑屏。没有 UI 就不进入「菜单暂停」，只停渲染。
            var _ui:* = Boolean(GameUI.I) ? GameUI.I.getUI() : null;
            if(Boolean(_ui))
            {
               GameEvent.dispatchEvent("PAUSE_GAME");
               this._isPauseGame = true;
               _ui.pause();
               MainGame.I.stage.dispatchEvent(new DataEvent("5d_message",false,false,JSON.stringify(["game_pause"])));
            }
         }
         this._isRenderGame = false;
         // 只有"真暂停"（菜单/切后台，_isPauseGame=true）才停代理层。
         // 时停/必杀走的是 EffectCtrl.freeze()->pause()（无参），此时 _isPauseGame 仍为 false、
         // 渲染继续，代理必须继续烘 —— 写成字面量 true 会让时停的灰度永远出不来。
         try
         {
            FilterProxyManager.I.setPaused(this._isPauseGame);
         }
         catch(fpErr:Error)
         {
         }
      }
      
      public function resume(param1:Boolean = false) : void
      {
         if(!this._gameRunning)
         {
            return;
         }
         this._gameStartAndPause = false;
         if(param1 && Boolean(this._isPauseGame))
         {
            GameEvent.dispatchEvent("RESUME_GAME");
            this._isPauseGame = false;
            if(Boolean(GameUI.I) && Boolean(GameUI.I.getUI()))
            {
               GameUI.I.getUI().resume();
            }
            MainGame.I.stage.dispatchEvent(new DataEvent("5d_message",false,false,JSON.stringify(["game_resume"])));
         }
         KeyBoarder.focus();
         this._isRenderGame = true;
         try
         {
            FilterProxyManager.I.setPaused(this._isPauseGame);
         }
         catch(fpErr2:Error)
         {
         }
      }

        public function isPauseGame() : Boolean
        {
           return this._isPauseGame;
        }

        /**
         * 局内重开（移植自3.7扩展 RESTART BATTLE 交互，但重置逻辑按当前工程3.3架构重写）。
         * 保留 p1Wins / p2Wins，重置当前回合的角色、计时、动态对象、特效、AI 与摄像机。
         * 执行期间保持 _isPauseGame=true，完成后通过 resume(true) 恢复游戏循环。
         */
        public function restartBattle() : void
        {
           if(this.isResetting || !this._gameRunning || !this.gameState)
           {
              return;
           }
           this.isResetting = true;
           this._isPauseGame = true;
           this._isRenderGame = false;

           var p1Wins:int = this.gameRunData.p1Wins;
           var p2Wins:int = this.gameRunData.p2Wins;

           // 1. 清除子弹、飞行道具、特效滤镜等动态对象（保留 FighterMain / Assister 组对象）
           this.clearDynamicSprites();
           // 2. 清空 EffectCtrl 中所有活动特效与震屏/慢放/黑幕状态
           EffectCtrl.I.clearAll();
           // 角色还活着，只失效不销毁
           try
           {
              FilterProxyManager.I.invalidateAll();
           }
           catch(fpErr2:Error)
           {
           }
           // 3. 清空连击统计与地面接触缓存
           GameLogic.clearAllHits();

           // 4. 重置回合计时（保留当前 round，不改变双方胜场）
           this.gameRunData.gameTime = this.gameRunData.gameTimeMax;
             this._renderTimeFrame = 0;
           this.gameRunData.isTimerOver = false;
           this.gameRunData.isDrawGame = false;
           this.gameRunData.lastWinner = null;
           this.gameRunData.lastWinnerTeam = null;
           this.gameRunData.lastLoserData = null;
           this.gameRunData.lastLoserQi = 0;
             this.gameRunData.continueLoser = null;
           this.fightFinished = false;

           // 5. 角色位置/朝向/速度/HP/动画/UI 复位（复用 GameState.resetFight 的跨回合逻辑）
           if(GameMode.isTagMode() && Boolean(this._tagCtrl))
           {
              this._tagCtrl.prepareRoundStart();
           }
           this.gameState.resetFight(this.gameRunData.p1FighterGroup,this.gameRunData.p2FighterGroup);
             if(Boolean(GameUI.I) && Boolean(GameUI.I.getUI()))
             {
                GameUI.I.getUI().hideHits(1);
                GameUI.I.getUI().hideHits(2);
                  GameUI.I.getUI().clearStartAndEnd();
             }

           // 6. AI/操作控制器与 Buff 复位
           this.resetAllFighterCtrls();

           // 7. 恢复胜场快照
           this.gameRunData.p1Wins = p1Wins;
           this.gameRunData.p2Wins = p2Wins;

           // 8. 重新播放回合开始（训练模式直接开打，与 buildNextRound 逻辑一致）
           if(GameMode.currentMode == 40 && !TrainingCtrler.SAY_INTRO)
           {
              this.actionEnable = true;
           }
           else
           {
              this._startCtrl = new GameStartCtrl(this.gameState);
              this._startCtrl.startNextRound();
              this.actionEnable = false;
           }
           GameEvent.dispatchEvent("ROUND_START");
             GameInputer.clearInput();

           this.isResetting = false;
           // 恢复游戏循环；resume 会隐藏暂停菜单并派发 RESUME_GAME。
           this.resume(true);
        }

        /**
         * 遍历 gameState 中所有 IGameSprite，只保留 FighterMain 与 Assister，
         * 其余（子弹/飞行道具/BitmapFilterView 等）从显示层、TeamMap、GameState 移除。
         */
        private function clearDynamicSprites() : void
        {
           var list:Vector.<IGameSprite> = this.gameState.getGameSprites();
           var i:int = list.length - 1;
           while(i >= 0)
           {
              var s:IGameSprite = list[i];
              if(!(s is FighterMain) && !(s is Assister))
              {
                 this.removeGameSprite(s,true);
              }
              i--;
           }
        }

        private function resetAllFighterCtrls() : void
        {
           this.resetGroupFighterCtrls(this.gameRunData.p1FighterGroup,1);
           this.resetGroupFighterCtrls(this.gameRunData.p2FighterGroup,2);
        }

        private function resetGroupFighterCtrls(param1:GameRunFighterGroup, param2:int) : void
        {
           if(!param1)
           {
              return;
           }
           this.resetOneFighterCtrl(param1.fighter1,param2);
           this.resetOneFighterCtrl(param1.fighter2,param2);
           this.resetOneFighterCtrl(param1.fighter3,param2);
        }

        private function resetOneFighterCtrl(param1:FighterMain, param2:int) : void
        {
           if(!param1 || !param1.isAlive)
           {
              return;
           }
             // 回合格斗数据复位：气/能量/辅助槽/受击状态全部回到开局值。
             param1.qi = Math.min(param1.qiMax,(GameData.I.config.initialQi >= 0 ? Number(GameData.I.config.initialQi) : 100));  // 2026-11-12：角色复位按设置里的初始气量恢复，原来写死 0 会把气清空（跨回合继承走 gameEnd 那条链，不受影响）
             param1.energy = param1.energyMax;
             param1.energyOverLoad = false;
             param1.fzqi = param1.fzqiMax;
             param1.isSteelBody = false;
             param1.isSuperSteelBody = false;
             param1.hurtHit = null;
             param1.defenseHit = null;
             param1.lastHitVO = null;
             param1.clearHurtHits();
             param1.setVelocity(0,0);
             param1.setVec2(0,0);
           this.setFighterActionCtrl(param1,param2);
           if(Boolean(param1.getBuffCtrl()))
           {
              param1.getBuffCtrl().reset();
           }
        }
      
      public function gameEnd(param1:FighterMain, param2:FighterMain) : void
      {
         if(!this.autoEndRoundAble)
         {
            return;
         }
         if(Boolean(this._endCtrl))
         {
            return;
         }
         this.doGameEnd(param1,param2);
      }
      
      public function doGameEnd(param1:FighterMain, param2:FighterMain) : void
      {
         this.gameRunData.lastWinnerTeam = param1.team;
         this.gameRunData.lastWinner = param1;
         this.gameRunData.lastLoserData = param2.data;
         this.gameRunData.lastLoserQi = param2.qi;
         switch(int(param1.team.id) - 1)
         {
            case 0:
               ++this.gameRunData.p1Wins;
               if(param2.hp <= 0 && Boolean(GameMode.isAcrade()))
               {
                  GameLogic.addScoreByKO();
               }
               break;
            case 1:
               ++this.gameRunData.p2Wins;
         }
         this._endCtrl = new GameEndCtrl();
         this._endCtrl.initlize(param1,param2);
         this.actionEnable = false;
         GameEvent.dispatchEvent("ROUND_END");
      }
      
      private function render() : void
      {
         var _loc1_:Boolean = false;
         var _loc2_:Boolean = false;
         this.renderPause();
         if(this._isPauseGame)
         {
            return;
         }
         ++this.renderFrame;
         // 2026-12-03：动作看门狗。必须放在 !_isRenderGame 早退之前 —— 角色卡死时
         // 可能连 renderAnimate 都不再被调用（只靠 justRender 维持），按帧遍历精灵才兜得住。
         this.tickFighterWatchdog();
         EffectCtrl.I.render();
         this.gameState.render();
         // 换人模式(TAG)：换人必须在 sprite 迭代之外执行，且空中换人的时停计数也要在
         // if(!_isRenderGame) 之前 tick（时停期间 _isRenderGame=false，但 EffectCtrl 仍在渲染目标）。
         if(Boolean(this._tagCtrl))
         {
            this._tagCtrl.render();
         }
         if(!this._isRenderGame)
         {
            return;
         }
         this.checkRenderAnimate();
         if(Boolean(this._mainLogicCtrl))
         {
            this._mainLogicCtrl.render();
         }
         if(Boolean(this._startCtrl))
         {
            this.actionEnable = false;
            _loc1_ = Boolean(this._startCtrl.render());
            if(_loc1_)
            {
               this._startCtrl.destory();
               this._startCtrl = null;
               this.actionEnable = true;
               this.gameRunData.setAllowLoseHP(true);
               if(this._gameStartAndPause)
               {
                  this.pause(true);
                  this._gameStartAndPause = false;
               }
            }
         }
         if(Boolean(this._endCtrl))
         {
            _loc2_ = Boolean(this._endCtrl.render());
            if(_loc2_)
            {
               this._endCtrl.destory();
               this._endCtrl = null;
               this.runNext();
            }
         }
         if(Boolean(this._trainingCtrl))
         {
            this._trainingCtrl.render();
         }
      }
      
      /**
       * 2026-12-03：每帧遍历角色，驱动 FighterMcCtrler 的动作看门狗。
       * 不依赖 renderAnimate（角色卡死时它可能整条链都不再被调用）。
       */
      private function tickFighterWatchdog() : void
      {
         if(this.gameState == null)
         {
            return;
         }
         var list:Vector.<IGameSprite> = this.gameState.getGameSprites();
         if(list == null || list.length < 1)
         {
            return;
         }
         // 看门狗可能触发 forceEndStuckAction → removeGameSprite，不能在原 Vector 上边遍历边删
         list = list.concat();
         var now:int = getTimer();
         var i:int = 0;
         while(i < list.length)
         {
            var sp:IGameSprite = list[i];
            if(sp is FighterMain && !sp.isDestoryed())
            {
               var fm:FighterMain = sp as FighterMain;
               var ctr:FighterCtrler = fm.getCtrler();
               if(ctr != null)
               {
                  var mc:FighterMcCtrler = ctr.getMcCtrl();
                  if(mc != null)
                  {
                     mc.watchAction(now);
                  }
               }
            }
            i++;
         }
      }

      private function checkRenderAnimate() : void
      {
         if(this._renderAnimateGap > 0)
         {
            if(this._renderAnimateFrame++ >= this._renderAnimateGap)
            {
               this._renderAnimateFrame = 0;
               this.renderAnimate();
            }
         }
         else
         {
            this.renderAnimate();
         }
      }
      
      private function renderAnimate() : void
      {
         if(Boolean(this._mainLogicCtrl))
         {
            this._mainLogicCtrl.renderAnimate();
         }
         if(this.actionEnable && !this._startCtrl && !this._endCtrl)
         {
            this.renderGameTime();
         }
      }
      
      private function renderGameTime() : void
      {
         if(this.gameRunData.gameTimeMax != -1)
         {
            if(++this._renderTimeFrame > 30)
            {
               this._renderTimeFrame = 0;
               --this.gameRunData.gameTime;
               if(this.gameRunData.gameTime <= 0)
               {
                  this.timeover();
               }
            }
         }
      }
      
      private function timeover() : void
      {
         Debugger.log("time over!!!");
         this.actionEnable = false;
         var _loc1_:FighterMain = this.gameRunData.p1FighterGroup.currentFighter;
         var _loc2_:FighterMain = this.gameRunData.p2FighterGroup.currentFighter;
         this.gameRunData.isTimerOver = true;
         // 2v2/1v2: 全队存活 fighter HP 总和比较
         if (GameMode.isDuoMode() || GameMode.is1v2Mode()) {
            var _p1Hp:Number = _p1TeamHp(this.gameRunData.p1FighterGroup);
            var _p2Hp:Number = _p1TeamHp(this.gameRunData.p2FighterGroup);
            if (_p1Hp == _p2Hp) { this.drawGame(); return; }
            if (_p1Hp > _p2Hp) { this.gameEnd(_loc1_,_loc2_); }
            else { this.gameEnd(_loc2_,_loc1_); }
            return;
         }
         if(_loc1_.hp == _loc2_.hp)
         {
            this.drawGame();
            return;
         }
         if(_loc1_.hp > _loc2_.hp)
         {
            this.gameEnd(_loc1_,_loc2_);
         }
         else
         {
            this.gameEnd(_loc2_,_loc1_);
         }
      }

      private function _p1TeamHp(param1:GameRunFighterGroup) : Number
      {
         var _sum:Number = 0;
         if (param1.fighter1 && param1.fighter1.isAlive) _sum += param1.fighter1.hp;
         if (param1.fighter2 && param1.fighter2.isAlive) _sum += param1.fighter2.hp;
         if (param1.fighter3 && param1.fighter3.isAlive) _sum += param1.fighter3.hp;
         return _sum;
      }
      
      public function drawGame() : void
      {
         if(Boolean(this._endCtrl))
         {
            return;
         }
         this.gameRunData.lastWinnerTeam = null;
         this.gameRunData.lastWinner = null;
         this.gameRunData.isDrawGame = true;
         this._endCtrl = new GameEndCtrl();
         this._endCtrl.drawGame();
         this.actionEnable = false;
      }
      
      private function runNext() : void
      {
         Debugger.log("GameMode.currentMode",GameMode.currentMode);
         this.gameRunData.nextRound();
         // 2v2/1v2: 双人同屏，三局两胜制（与单人模式一致），第二局回满血继续战斗
         // 换人模式(TAG)同理：共享血池没有「第二命」，一局一胜，打满三局两胜
         if (GameMode.isDuoMode() || GameMode.is1v2Mode() || GameMode.isTagMode()) {
            if (this.gameRunData.p1Wins < 2 && this.gameRunData.p2Wins < 2)
            {
               this.buildNextRound(false);
               this.gameRunData.lastWinner = null;
               return;
            }
            this.fightFinish();
            return;
         }
         if(GameMode.isTeamMode())
         {
            if(this.startNextTeamFight())
            {
               this.buildNextRound(true);
               this.gameRunData.lastWinner = null;
               return;
            }
         }
         if(GameMode.isSingleMode())
         {
            if(this.gameRunData.p1Wins < 2 && this.gameRunData.p2Wins < 2)
            {
               this.buildNextRound(false);
               this.gameRunData.lastWinner = null;
               return;
            }
         }
         this.fightFinish();
      }
      
      private function startNextTeamFight() : Boolean
      {
         var _loc1_:* = null;
         var _loc2_:* = null;
         if(this.gameRunData.isDrawGame)
         {
            _loc1_ = this.gameRunData.p1FighterGroup.getNextFighter();
            _loc2_ = this.gameRunData.p2FighterGroup.getNextFighter();
            if(!_loc1_ && !_loc2_)
            {
               return true;
            }
            if(Boolean(_loc1_) && !_loc2_)
            {
               this.gameRunData.lastWinnerTeam = this.gameRunData.p1FighterGroup.currentFighter.team;
               return false;
            }
            if(!_loc1_ && Boolean(_loc2_))
            {
               this.gameRunData.lastWinnerTeam = this.gameRunData.p2FighterGroup.currentFighter.team;
               return false;
            }
            this.nextFighter(this.gameRunData.p1FighterGroup);
            this.nextFighter(this.gameRunData.p2FighterGroup);
            return true;
         }
         switch(int(this.gameRunData.lastWinnerTeam.id) - 1)
         {
            case 0:
               return this.nextFighter(this.gameRunData.p2FighterGroup);
            case 1:
               return this.nextFighter(this.gameRunData.p1FighterGroup);
            default:
               this.gameRunData.lastWinnerTeam = null;
               return true;
         }
      }
      
      private function nextFighter(param1:GameRunFighterGroup) : Boolean
      {
         if(!param1)
         {
            return false;
         }
         var _loc2_:TeamVO = param1.currentFighter.team;
         var _loc3_:FighterMain = param1.getNextFighter();
         if(!_loc3_)
         {
            return false;
         }
         if(Boolean(this.gameRunData.lastLoserData))
         {
            if(this.gameRunData.lastLoserData.comicType == _loc3_.data.comicType)
            {
               _loc3_.qi = this.gameRunData.lastLoserQi + 100;
               if(_loc3_.qi > 300)
               {
                  _loc3_.qi = 300;
               }
            }
         }
			this.removeFighter(param1.currentFighter);
			param1.removeCurrentFighter();
			param1.currentFighter = _loc3_;
			if (!this.addFighter(param1.currentFighter,_loc2_.id)) return false;
			return true;
      }
      
      public function slow(param1:Number) : void
      {
         var _loc2_:Number = 30 / param1;
         this.setAnimateFPS(_loc2_);
         this._mainLogicCtrl.setSpeedPlus(GameConfig.SPEED_PLUS_DEFAULT / param1);
         this.gameState.camera.tweenSpd = GameConfig.CAMERA_TWEEN_SPD * param1;
      }
      
      public function slowResume() : void
      {
         this.setAnimateFPS(30);
         this._mainLogicCtrl.setSpeedPlus(GameConfig.SPEED_PLUS_DEFAULT);
         this.gameState.camera.tweenSpd = GameConfig.CAMERA_TWEEN_SPD;
      }
      
      public function setFighterActionCtrl(param1:FighterMain, param2:int, param3:Boolean = false) : void
      {
         var _loc4_:* = null;
         if(!param1)
         {
            return;
         }
         // 注：原条件 GameMode.isWatch() 默认 param1=true，会把 TRAINING(40) 也判为观战，
         // 导致重开时双方都被替换为 AI。改为 isWatch(false) 与 addFighter 保持一致：
         // 训练模式（TRAINING）属于玩家 vs 玩家，不是观战，重开时不应重置控制权。
         if(param3 || Boolean(GameMode.isWatch(false)) || param2 == 2 && (Boolean(GameMode.isVsCPU(false)) || Boolean(GameMode.isAcrade())))
         {
            _loc4_ = new FighterAICtrl();
            (_loc4_ as FighterAICtrl).AILevel = MessionModel.I.AI_LEVEL;
            (_loc4_ as FighterAICtrl).fighter = param1;
         }
         else
         {
            _loc4_ = new FighterKeyCtrl();
            (_loc4_ as FighterKeyCtrl).inputType = param2 == 1 ? "P1" : "P2";
            (_loc4_ as FighterKeyCtrl).classicMode = GameData.I.config.keyInputMode == 1;
         }
         param1.setActionCtrl(_loc4_);
      }

      /** P1/P2 切换：单手柄模型。joyTarget: 0=跟随切换, 1=固定P1, 2=固定P2。玩家控制角色读"P1"输入通道（手柄 joy_p1） */
      public function switchControlPlayer(controlP1:Boolean) : void
      {
         var _p1f:FighterMain = this.gameRunData.p1FighterGroup.currentFighter;
         var _p2f:FighterMain = this.gameRunData.p2FighterGroup.currentFighter;
         if (!_p1f || !_p2f || !_p1f.team || !_p2f.team) return;
         // 依据手柄设置（joyTarget）决定实际控制方：0=跟随切换控制, 1=手柄固定控制P1, 2=手柄固定控制P2
         var joyTarget:int = GameInterfaceManager.config.joyTarget;
         var effectiveP1:Boolean = joyTarget == 1 ? true : (joyTarget == 2 ? false : controlP1);
         if (effectiveP1) {
            // 默认：P1读P1输入, P2读P2输入
            var _p1c:FighterKeyCtrl = new FighterKeyCtrl();
            _p1c.inputType = "P1";
            _p1c.classicMode = GameData.I.config.keyInputMode == 1;
            _p1f.setActionCtrl(_p1c);
            var _p2c:FighterKeyCtrl = new FighterKeyCtrl();
            _p2c.inputType = "P2";
            _p2c.classicMode = GameData.I.config.keyInputMode == 1;
            _p2f.setActionCtrl(_p2c);
         } else {
            // 切换：P1读P2输入(发呆), P2读P1输入(玩家控制P2)
            var _p1s:FighterKeyCtrl = new FighterKeyCtrl();
            _p1s.inputType = "P2";
            _p1s.classicMode = GameData.I.config.keyInputMode == 1;
            _p1f.setActionCtrl(_p1s);
            var _p2s:FighterKeyCtrl = new FighterKeyCtrl();
            _p2s.inputType = "P1";
            _p2s.classicMode = GameData.I.config.keyInputMode == 1;
            _p2f.setActionCtrl(_p2s);
         }
      }

      public function toggleFighterAI(param1:FighterMain, param2:int, param3:Boolean) : void
      {
         var _loc4_:* = null;
         if(!param1)
         {
            return;
         }
         if(param3)
         {
            _loc4_ = new FighterAICtrl();
            (_loc4_ as FighterAICtrl).AILevel = MessionModel.I.AI_LEVEL;
            (_loc4_ as FighterAICtrl).fighter = param1;
         }
         else
         {
            _loc4_ = new FighterKeyCtrl();
            (_loc4_ as FighterKeyCtrl).inputType = param2 == 1 ? "P1" : "P2";
            (_loc4_ as FighterKeyCtrl).classicMode = GameData.I.config.keyInputMode == 1;
         }
         param1.setActionCtrl(_loc4_);
      }
      
      private function setAnimateFPS(param1:Number) : void
      {
         this._renderAnimateGap = Math.ceil(GameConfig.FPS_GAME / param1) - 1;
         this._renderAnimateFrame = 0;
      }
   }
}

