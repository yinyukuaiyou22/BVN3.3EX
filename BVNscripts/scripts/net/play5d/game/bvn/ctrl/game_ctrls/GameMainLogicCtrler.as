package net.play5d.game.bvn.ctrl.game_ctrls
{
   import flash.geom.Rectangle;
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.ctrl.*;
   import net.play5d.game.bvn.data.TeamMap;
   import net.play5d.game.bvn.data.TeamVO;
   import net.play5d.game.bvn.data.HitType;
   import net.play5d.game.bvn.fighter.FighterAttacker;
   import net.play5d.game.bvn.fighter.FighterMain;
   import net.play5d.game.bvn.fighter.ctrler.ClashResolver;
   import net.play5d.game.bvn.fighter.models.ClashVerdictVO;
   import net.play5d.game.bvn.fighter.models.HitVO;
   import net.play5d.game.bvn.interfaces.*;
   import net.play5d.game.bvn.map.MapMain;
   import net.play5d.game.bvn.state.GameState;
   
   public class GameMainLogicCtrler
   {
      
      public var renderHit:Boolean = true;
      
      private var _gameState:GameState;
      
      private var _leftSide:Number = 0;
      
      private var _rightSide:Number = 0;
      
      private var _teamMap:TeamMap;
      
      private var _renderAnimate:Boolean;
      
      // 2026-10-21 卡死修复：按「角色+阶段」去重，只记每个角色每种异常的第一条。
      // 原实现整局只记第一条，导致真正的异常被更早的无关异常挡掉、永远看不到。
      private var _renderErrLoggedKeys:Object = {};
      
      public function GameMainLogicCtrler()
      {
         super();
      }
      
      public function initlize(param1:GameState, param2:TeamMap, param3:MapMain) : void
      {
         this._gameState = param1;
         this._teamMap = param2;
         this._leftSide = param3.left + 10;
         this._rightSide = param3.right - 10;
      }
      
      public function setSpeedPlus(param1:Number) : void
      {
         var _loc2_:TeamVO = null;
         var _loc3_:int = 0;
         var _loc4_:int = 0;
         var _loc5_:IGameSprite = null;
         var _loc6_:int = 0;
         GameConfig.SPEED_PLUS = param1;
         var _loc7_:int = int(this._teamMap.teams.length);
         _loc3_ = 0;
         while(_loc3_ < _loc7_)
         {
            _loc2_ = this._teamMap.teams[_loc3_];
            _loc4_ = int(_loc2_.children.length);
            _loc6_ = 0;
            while(_loc6_ < _loc4_)
            {
               _loc5_ = _loc2_.children[_loc6_];
               if(Boolean(_loc5_) && !_loc5_.isDestoryed())
               {
                  _loc5_.setSpeedRate(param1);
               }
               _loc6_++;
            }
            _loc3_++;
         }
      }
      
      public function destory() : void
      {
      }
      
      public function render() : void
      {
         this.renderMainLogic();
      }
      
      private function renderMainLogic() : void
      {
         var _loc1_:int = 0;
         var _loc2_:int = 0;
         var _loc3_:int = 0;
         var _loc4_:int = 0;
         var _loc5_:IGameSprite = null;
         var _loc6_:IGameSprite = null;
         var _loc7_:TeamVO = null;
         var _loc8_:TeamVO = null;
         var _loc9_:* = undefined;
         var _loc10_:* = undefined;
         var _loc11_:int = 0;
         var _loc12_:Vector.<TeamVO> = this._teamMap.teams;
         var _loc13_:int = int(_loc12_.length);
         var _loc14_:Vector.<IGameSprite> = this._gameState.getGameSprites();
         _loc4_ = 0;
         while(_loc4_ < _loc14_.length)
         {
            this.renderGameSprite(_loc14_[_loc4_]);
            _loc4_++;
         }
         _loc4_ = 0;
         while(_loc4_ < _loc13_)
         {
            _loc8_ = _loc12_[_loc4_];
            _loc10_ = _loc8_.children;
            _loc1_ = 0;
            while(_loc1_ < _loc10_.length)
            {
               _loc6_ = _loc10_[_loc1_];
               if(!(_loc6_ == null || _loc6_.isDestoryed()))
               {
                  _loc2_ = _loc4_ + 1;
                  while(_loc2_ < _loc13_)
                  {
                     _loc7_ = _loc12_[_loc2_];
                     _loc9_ = _loc7_.children;
                     _loc11_ = int(_loc9_.length);
                     _loc3_ = 0;
                     while(_loc3_ < _loc11_)
                     {
                        _loc5_ = _loc9_[_loc3_];
                        if(!(_loc5_ == null || _loc5_.isDestoryed()))
                        {
                           this.checkBodyHit(_loc6_,_loc5_);
                           if(this._renderAnimate)
                           {
                              this.checkHit(_loc6_,_loc5_);
                           }
                        }
                        _loc3_++;
                     }
                     _loc2_++;
                  }
               }
               _loc1_++;
            }
            _loc4_++;
         }
         this._renderAnimate = false;
      }
      
      public function renderAnimate() : void
      {
         this._renderAnimate = true;
      }
      
      private function checkBodyHit(param1:IGameSprite, param2:IGameSprite) : void
      {
         var ba:BaseGameSprite = null;
         var bb:BaseGameSprite = null;
         var bodyA:Rectangle = null;
         var bodyB:Rectangle = null;
         var bodyHit:Rectangle = null;
         var vecA:Number = NaN;
         var vecB:Number = NaN;
         var overVec:Object = null;
         var vo:Object = null;
         var vo2:Object = null;
         var A:IGameSprite = null;
         var B:IGameSprite = null;
         A = param1;
         B = param2;
         var getVec:* = function(param1:Number):Object
         {
            var _loc2_:Number = bb.heavy / ba.heavy * 0.5;
            if(_loc2_ > 0.9)
            {
               _loc2_ = 0.9;
            }
            if(_loc2_ < 0.1)
            {
               _loc2_ = 0.1;
            }
            var _loc3_:* = param1 * _loc2_;
            var _loc4_:* = param1 * (1 - _loc2_);
            if(A.getIsTouchSide() && B.getIsTouchSide())
            {
               _loc3_ = param1;
               _loc4_ = param1;
            }
            else if(A.getIsTouchSide())
            {
               _loc3_ = 0;
               _loc4_ = param1;
            }
            else if(B.getIsTouchSide())
            {
               _loc4_ = 0;
               _loc3_ = param1;
            }
            return {
               "A":_loc3_,
               "B":_loc4_
            };
         };
         if(!this.renderHit)
         {
            return;
         }
         if(A is BaseGameSprite == false)
         {
            return;
         }
         if(B is BaseGameSprite == false)
         {
            return;
         }
         ba = A as BaseGameSprite;
         bb = B as BaseGameSprite;
         if(ba.isCross || bb.isCross)
         {
            return;
         }
         bodyA = A.getBodyArea();
         bodyB = B.getBodyArea();
         if(bodyA == null)
         {
            return;
         }
         if(bodyB == null)
         {
            return;
         }
         bodyHit = bodyA.intersection(bodyB);
         if(!bodyHit || bodyHit.isEmpty())
         {
            return;
         }
         vecA = ba.getVecX();
         vecB = bb.getVecX();
         if(ba.x < bb.x)
         {
            if(vecA < 0 && vecA < vecB || vecB > 0 && vecB > vecA)
            {
               return;
            }
            if(bodyHit.width > 2)
            {
               if(!overVec)
               {
                  overVec = getVec(5 * GameConfig.SPEED_PLUS);
               }
               ba.move(-overVec.A);
               bb.move(overVec.B);
            }
         }
         else
         {
            if(vecA > 0 && vecA > vecB || vecB < 0 && vecB < vecA)
            {
               return;
            }
            if(bodyHit.width > 2)
            {
               if(!overVec)
               {
                  overVec = getVec(5 * GameConfig.SPEED_PLUS);
               }
               ba.move(overVec.A);
               bb.move(-overVec.B);
            }
         }
         if(vecA != 0)
         {
            vo = getVec(vecA);
            bb.move(vo.B);
            ba.move(-vo.A);
         }
         if(vecB != 0)
         {
            vo2 = getVec(vecB);
            ba.move(vo2.A);
            bb.move(-vo2.B);
         }
      }
      
      /**
       * 2026-10-21 卡死修复：render() 与 renderAnimate() 拆成两个独立 try。
       *
       * 原实现把两件事放在同一个 try 里，且 render() 在前 —— 只要角色在 render() 里抛一次异常
       * （受击灵爆期最可能：renderHurtBreak() 解引用 _actionCtrler），同帧的 renderAnimate()
       * 就被整块跳过。而受击僵直 / 灵爆钢体 / 灵爆命中 三个计时器的唯一递减点全在 renderAnimate()
       * 里，于是三者同时停摆：
       *   _hurtHoldFrame    -> 永远回不到 0 -> 永久受击僵直
       *   _explodeSteelFrame-> 永远清不掉   -> 永久金身（黄色辉光常驻）
       *   _explodeHitFrame  -> 永远到不了 8 -> 没有 idle() 出口
       * 而 FighterMcCtrler.renderHurt() 里两道安全网又被 explodeSteelFrame 门控（自锁）。
       */
      private function renderGameSprite(param1:IGameSprite) : void
      {
         if(!param1 || param1.isDestoryed()) return;
         var _loc3_:BaseGameSprite = null;
         var _loc2_:Boolean = false;
         try
         {
            GameLogic.fixGameSpritePosition(param1);
            if(param1 is BaseGameSprite)
            {
               _loc3_ = param1 as BaseGameSprite;
               _loc2_ = Boolean(GameLogic.isInAir(_loc3_));
               if(_loc2_)
               {
                  _loc3_.applayG(12);
               }
               _loc3_.setInAir(_loc2_);
            }
            param1.render();
         }
         catch(e:Error)
         {
            this.logRenderError(param1,e,"render");
         }
         // 动画推进必须独立于上面的渲染异常：受击/钢体计时器只在这里递减
         try
         {
            if(Boolean(this._renderAnimate) && !param1.isDestoryed())
            {
               param1.renderAnimate();
            }
         }
         catch(e:Error)
         {
            this.logRenderError(param1,e,"renderAnimate");
         }
      }
      
      private function logRenderError(param1:IGameSprite, param2:Error, param3:String) : void
      {
         var _loc4_:String = param1 is FighterMain ? (param1 as FighterMain).id : "NA";
         var _loc5_:String = _loc4_ + "|" + param3;
         if(Boolean(this._renderErrLoggedKeys[_loc5_]))
         {
            return;
         }
         this._renderErrLoggedKeys[_loc5_] = true;
         var _loc6_:String = "";
         try { _loc6_ = param2.getStackTrace(); } catch(_e:Error) { _loc6_ = ""; }
         Debugger.log("RENDER_ERR[" + param3 + "] fighter=" + _loc4_ + " :", param2, _loc6_);
      }
      
      private function checkHit(param1:IGameSprite, param2:IGameSprite) : void
      {
         var _loc3_:Rectangle = null;
         var _loc4_:Rectangle = null;
         if(!this.renderHit)
         {
            return;
         }
         // 2026-10-21：逐帧诊断日志已关（每帧 N 条 + Debugger.log 同步 flush 会直接吃掉手机帧时间）
         // 需要复现时改成 true，或在 Debugger 里打开 DIAG_HURT
         if(Debugger.DIAG_HURT)
         {
            try { Debugger.log("【判定时序】param1.allowBeHit=" + (param1 is BaseGameSprite ? (param1 as BaseGameSprite).isAllowBeHit : "N/A") + " param2.allowBeHit=" + (param2 is BaseGameSprite ? (param2 as BaseGameSprite).isAllowBeHit : "N/A") + " _renderAnimate=" + this._renderAnimate); } catch (e:Error) {}
         }
         var _loc5_:Array = param1.getCurrentHits();
         var _loc6_:Array = param2.getCurrentHits();
         // 不可被打有两个来源（2026-10-30）：
         //   ① isAllowBeHit —— 控制器在状态切换时写（冲刺/出招/钢体/替身术…），属于角色自身状态；
         //   ② tagInvincibleFrame —— 换人无敌窗口，属于 TAG 子系统自己的谓词。
         // 换人无敌**不能**再借 ①：那个标志不会每帧刷新，写 false 之后窗口结束没人复位，
         // 角色站着不动就会永久不可被打（实测 bug）。
         var _tagInv1:Boolean = param1 is FighterMain && (param1 as FighterMain).tagInvincibleFrame > 0;
         var _tagInv2:Boolean = param2 is FighterMain && (param2 as FighterMain).tagInvincibleFrame > 0;
         if(_tagInv1 || param1 is BaseGameSprite && !(param1 as BaseGameSprite).isAllowBeHit)
         {
            _loc3_ = null;
         }
         else
         {
            _loc3_ = param1.getBodyArea();
         }
         if(_tagInv2 || param2 is BaseGameSprite && !(param2 as BaseGameSprite).isAllowBeHit)
         {
            _loc4_ = null;
         }
         else
         {
            _loc4_ = param2.getBodyArea();
         }
         var _loc7_:Object = this.getHitObj(_loc5_,_loc4_);
         var _loc8_:Object = this.getHitObj(_loc6_,_loc3_);
         // 2026-11-27 拼招：只有两向同时命中、且双方本帧都还没参与过裁决，才进裁决。
         // 裁决只读数值（重击/击倒/面长/后出），不看遍历顺序 —— 见 doc/clash/plan.md。
         var _loc9_:ClashVerdictVO = null;
         if(Boolean(_loc7_) && Boolean(_loc8_) && !this.isClashClaimed(param1) && !this.isClashClaimed(param2))
         {
            _loc9_ = ClashResolver.I.judge(_loc7_.hitVO,param1,_loc8_.hitVO,param2,_loc7_.hitRect,_loc8_.hitRect);
         }
         if(Boolean(_loc9_))
         {
            this.applyClash(_loc9_,param1,param2);
            return;
         }
         if(Boolean(_loc7_))
         {
            param2.beHit(_loc7_.hitVO,_loc7_.hitRect);
            param1.hit(_loc7_.hitVO,param2);
         }
         if(Boolean(_loc8_))
         {
            param1.beHit(_loc8_.hitVO,_loc8_.hitRect);
            param2.hit(_loc8_.hitVO,param1);
         }
      }
      
      private function getHitObj(param1:Array, param2:Rectangle) : Object
      {
         var _loc3_:int = 0;
         var _loc4_:Rectangle = null;
         var _loc5_:HitVO = null;
         var _loc6_:Rectangle = null;
         if(!param2)
         {
            return null;
         }
         if(!param1 || param1.length < 1)
         {
            return null;
         }
         var _loc7_:int = int(param1.length);
         _loc3_ = 0;
         while(_loc3_ < _loc7_)
         {
            _loc5_ = param1[_loc3_];
            if(_loc5_ != null)
            {
               _loc6_ = _loc5_.currentArea;
               if(_loc6_ != null)
               {
                  _loc4_ = _loc6_.intersection(param2);
                  if(Boolean(_loc4_) && _loc4_.isEmpty() == false)
                  {
                     return {
                        "hitVO":_loc5_,
                        "hitRect":_loc4_
                     };
                  }
               }
            }
            _loc3_++;
         }
         return null;
      }
      
      /**
       * 该精灵（或其攻击体主人）是否刚参与过拼招裁决。
       * 2026-11-29：原来只挡「同一帧」，实测同一次对撞会连着 5 帧重复判「同时」——
       * 每帧重放冻结/弹开/镜头，导致定格与镜头被反复重置（表现为「只生效一次」）。
       * 改成毫秒窗口去抖：窗口内直接不算拼招。
       */
      private function isClashClaimed(param1:IGameSprite) : Boolean
      {
         var _loc2_:FighterMain = param1 as FighterMain;
         if(_loc2_ == null && param1 is FighterAttacker)
         {
            _loc2_ = (param1 as FighterAttacker).getOwner() as FighterMain;
         }
         if(_loc2_ == null || _loc2_.clashResolvedFrame < 0)
         {
            return false;
         }
         var _loc3_:int = Math.ceil(GameConfig.CLASH_DEBOUNCE_MS / 1000 * GameConfig.FPS_GAME);
         if(_loc3_ < 1)
         {
            _loc3_ = 1;
         }
         return GameCtrl.I.renderFrame - _loc2_.clashResolvedFrame < _loc3_;
      }
      
      /** 应用裁决：赢家拿纽带窗口，输家吃打防；同时出双方弹开。不调用 beHit。 */
      private function applyClash(param1:ClashVerdictVO, param2:IGameSprite, param3:IGameSprite) : void
      {
         var _loc4_:FighterMain = param1.fighterA;
         var _loc5_:FighterMain = param1.fighterB;
         _loc4_.clashResolvedFrame = GameCtrl.I.renderFrame;
         _loc5_.clashResolvedFrame = GameCtrl.I.renderFrame;
         if(Debugger.DIAG_CLASH)
         {
            Debugger.log("[CLASH] f=" + GameCtrl.I.renderFrame + " A=" + _loc4_.id + " fA=" + param1.startA + " rA=" + Math.round(param1.reachA) + " | B=" + _loc5_.id + " fB=" + param1.startB + " rB=" + Math.round(param1.reachB) + " => " + param1.reason);
         }
         Debugger.log("【拼招】f=" + GameCtrl.I.renderFrame + " " + _loc4_.id + " h" + (HitType.isHeavy(param1.hitA.hitType) ? 1 : 0) + "k" + (param1.hitA.hurtType == 1 ? 1 : 0) + " r" + Math.round(param1.reachA) + " s" + param1.startA + " | " + _loc5_.id + " h" + (HitType.isHeavy(param1.hitB.hitType) ? 1 : 0) + "k" + (param1.hitB.hurtType == 1 ? 1 : 0) + " r" + Math.round(param1.reachB) + " s" + param1.startB + " => " + param1.reason);
         if(param1.type == ClashVerdictVO.WIN_A)
         {
            _loc4_.grantClashLink();
            _loc5_.doClashGuard(param1.hitA,param1.rectAtoB);
         }
         else if(param1.type == ClashVerdictVO.WIN_B)
         {
            _loc5_.grantClashLink();
            _loc4_.doClashGuard(param1.hitB,param1.rectBtoA);
         }
         else
         {
            // 2026-11-29 用户定：势均力敌（四级全平）时定格，轻击 300ms / 重击 400ms；
            // 弹开距离轻击不变、重击 ×2（由 doClashRecoil 的 param4 选速度）。
            var _loc7_:Boolean = HitType.isHeavy(param1.hitA.hitType);
            _loc4_.doClashRecoil(_loc5_,param1.rectBtoA,param1.hitB,_loc7_);
            _loc5_.doClashRecoil(_loc4_,param1.rectAtoB,param1.hitA,_loc7_);
            // 定格复用引擎现成的 EffectCtrl.freeze（内部 GameCtrl.pause 无参 = 只停渲染，不弹暂停菜单）。
            // 闪光只在重击；镜头只在「重击 + 击倒」时拉近（缩放到 5），其余不动镜头。
            var _loc6_:int = _loc7_ ? GameConfig.CLASH_TIE_PAUSE_HEAVY : GameConfig.CLASH_TIE_PAUSE_LIGHT;
            if(_loc7_)
            {
               EffectCtrl.I.shine(16777215,0.35);
            }
            if(_loc7_ && param1.hitA.hurtType == 1 && Boolean(GameCtrl.I.gameState))
            {
               GameCtrl.I.gameState.cameraFocusClash(_loc4_.getDisplay(),_loc5_.getDisplay());
               // 定格期间世界暂停、镜头不渲染，焦距要等恢复后才生效：保持 15 拍（≈0.5s）再收镜。
               GameCtrl.I.gameState.holdClashCamera(15);
            }
            EffectCtrl.I.freeze(_loc6_);
         }
      }

      
      public function renderPause() : void
      {
      }
   }
}

