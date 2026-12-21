package net.play5d.game.bvn.fighter
{
   import flash.display.*;
   import flash.geom.Rectangle;
   import net.play5d.game.bvn.fighter.ctrler.FighterMcCtrler;
   import net.play5d.game.bvn.fighter.events.*;
   import net.play5d.game.bvn.fighter.models.FighterHitModel;
   import net.play5d.game.bvn.fighter.models.HitVO;
   import net.play5d.game.bvn.fighter.utils.*;
   import net.play5d.game.bvn.utils.*;
import net.play5d.game.bvn.Debugger;
   
   public class FighterMC
   {
      
      private var _mcCtrler:FighterMcCtrler;
      
      private var _fighter:FighterMain;
      
      private var _fighterDisplay:DisplayObject;
      
      private var _renderMainAnimate:Boolean = false;
      
      private var _renderMainAnimateFrame:int = 0;
      
      private var _curFrameName:String;
      
      private var _curMainFrameCount:int;
      
      private var _curFrameCount:int;
      
      private var _mc:MovieClip;
      
      private var _undefinedFrames:Array = [];
      
      /** 2026-10-30：缺失帧名的全局已报集合（跨实例去重，只影响日志频次） */
      private static var _loggedMissFrames:Object = {};

      /** 2026-12-03：帧脚本异常按「方法#帧号」去重，避免每帧刷屏 */
      private var _frameErrLogged:Object = {};

      private var _hurtFlyFrame:int = 0;
      
      private var _hurtDownFrame:int;
      
      private var _hurtFlyState:int;
      
      private var _hurtYMin:Number = 0;
      
      private var _isHeavyDownAttack:Boolean;
      
      private var _bodyAreaCache:McAreaCacher = new McAreaCacher("body");
      
      private var _hitAreaCache:McAreaCacher = new McAreaCacher("hit");
      
      private var _hitCheckAreaCache:McAreaCacher = new McAreaCacher("hit_check");
      
      private var _hitRangeInited:Boolean;
      
      private var _hitRangeObj:Object;
      
      private var _goFrameDelay:Object = null;
      
      private var _hitx:Number = 0;
      
      private var _hity:Number = 0;
      
      public function FighterMC()
      {
         super();
      }
      
      public function get currentFrameName() : String
      {
         return this._curFrameName;
      }
      
      public function getCurrentFrame() : int
      {
         return this._mc.currentFrame;
      }
      
      /** 主时间轴当前是否会被 `nextFrame()` 推进（`$mc_ctrler.stop()` 之后为 false）。 */
      public function get isRenderMainAnimate() : Boolean
      {
         return this._renderMainAnimate;
      }

      /** 主时间轴当前帧标签（区分 `si_erduan` 这类人物包标签，诊断用）。 */
      public function getCurrentLabel() : String
      {
         return this._mc != null ? this._mc.currentLabel : "";
      }

      public function getCurrentFrameCount() : int
      {
         return this._curFrameCount;
      }
      
      public function get x() : Number
      {
         return this._mc.x;
      }
      
      public function set x(param1:Number) : void
      {
         this._mc.x = this.x;
      }
      
      public function get y() : Number
      {
         return this._mc.y;
      }
      
      public function set y(param1:Number) : void
      {
         this._mc.y = param1;
      }
      
      public function initlize(param1:MovieClip, param2:FighterMain, param3:FighterMcCtrler) : void
      {
         this._mc = param1;
         this._fighter = param2;
         this._fighterDisplay = param2.getDisplay();
         this._mcCtrler = param3;
         param3.setMc(this);
      }
      
      public function destory() : void
      {
         if(Boolean(this._bodyAreaCache))
         {
            this._bodyAreaCache.destory();
            this._bodyAreaCache = null;
         }
         if(Boolean(this._hitAreaCache))
         {
            this._hitAreaCache.destory();
            this._hitAreaCache = null;
         }
         if(Boolean(this._hitCheckAreaCache))
         {
            this._hitCheckAreaCache.destory();
            this._hitCheckAreaCache = null;
         }
         this._fighter = null;
         this._fighterDisplay = null;
         this._undefinedFrames = null;
      }
      
      public function getChildByName(param1:String) : DisplayObject
      {
         return this._mc.getChildByName(param1);
      }
      
      public function renderAnimate() : void
      {
         if(this._renderMainAnimate)
         {
            if(this._renderMainAnimateFrame > 0)
            {
               if(--this._renderMainAnimateFrame <= 0)
               {
                  this._renderMainAnimate = false;
               }
               ++this._curMainFrameCount;
            }
            // 2026-12-03：人物包的帧脚本（如佐助 frame536/599）会抛 #1009/#1010。
            // 原实现让异常直接冒出 renderAnimate，MovieClip 停在坏帧上，后续 idle() 永远不执行，
            // 表现就是「放完 Si 角色卡死，暂停→继续只走一帧」。这里必须吞掉异常并强制越过该帧。
            try
            {
               this._mc.nextFrame();
            }
            catch(frameErr:Error)
            {
               this.logFrameError("nextFrame", this._mc.currentFrame, frameErr);
               try
               {
                  var skipFrame:int = this._mc.currentFrame;
                  if(skipFrame < this._mc.totalFrames)
                  {
                     skipFrame++;
                  }
                  else
                  {
                     skipFrame = 1;
                  }
                  this._mc.gotoAndStop(skipFrame);
               }
               catch(skipErr:Error)
               {
                  this.logFrameError("skip", this._mc.currentFrame, skipErr);
               }
            }
         }
         this.renderChildren();
         this.findBodyArea();
         this.findHitArea();
         if(this._hurtFlyState != 0)
         {
            this.renderHurtFly();
         }
         ++this._curFrameCount;
         if(Boolean(this._goFrameDelay))
         {
            if(this._goFrameDelay.delay-- <= 0)
            {
               if(this._goFrameDelay.call != undefined)
               {
                  this._goFrameDelay.call();
               }
               else
               {
                  this.goFrame(this._goFrameDelay.name,this._goFrameDelay.isPlay,this._goFrameDelay.playFrame,null);
               }
               this._goFrameDelay = null;
            }
         }
      }
      
      /** 帧脚本异常只按「帧号」记一次，避免每帧刷屏。 */
      private function logFrameError(param1:String, param2:int, param3:Error) : void
      {
         var key:String = param1 + "#" + param2;
         if(this._frameErrLogged[key])
         {
            return;
         }
         this._frameErrLogged[key] = true;
         try
         {
            Debugger.log("【帧脚本异常】" + key + " :", param3, param3.getStackTrace());
         }
         catch(e:Error)
         {
         }
      }

      private function renderChildren() : void
      {
         var _loc6_:* = undefined;
         var _loc1_:int = 0;
         var _loc2_:MovieClip = null;
         var _loc3_:String = null;
         var _loc4_:int = 0;
         var _loc5_:int = int(this._mc.numChildren);
         _loc1_ = 0;
         while(_loc1_ < _loc5_)
         {
            _loc2_ = this._mc.getChildAt(_loc1_) as MovieClip;
            if(Boolean(_loc2_))
            {
               _loc3_ = _loc2_.name;
               if(!(_loc3_ == "AImain" || _loc3_ == "bdmn" || _loc3_.indexOf("atm") != -1))
               {
                  _loc4_ = _loc2_.totalFrames;
                  if(_loc4_ >= 2)
                  {
                     _loc6_ = _loc2_.currentFrameLabel;
                     if("stop" !== _loc6_)
                     {
                        try
                        {
                           if(_loc2_.currentFrame == _loc4_)
                           {
                              _loc2_.gotoAndStop(1);
                           }
                           else
                           {
                              _loc2_.nextFrame();
                           }
                        }
                        catch(childErr:Error)
                        {
                           this.logFrameError("child:" + _loc3_, _loc2_.currentFrame, childErr);
                           try
                           {
                              _loc2_.nextFrame();
                           }
                           catch(e2:Error)
                           {
                           }
                        }
                     }
                  }
               }
            }
            _loc1_++;
         }
      }
      
      public function goFrame(param1:String, param2:Boolean = true, param3:int = 0, param4:Object = null) : void
      {
         this._curFrameName = param1;
         this._curMainFrameCount = 0;
         this._curFrameCount = 0;
         this._renderMainAnimate = param2;
         if(this._renderMainAnimate)
         {
            this._renderMainAnimateFrame = param3;
         }
         else
         {
            this._renderMainAnimateFrame = 0;
         }
         if(Boolean(param4) && (Boolean(param4.name || param4.call)) && int(param4.delay) > 0)
         {
            param4.isPlay = param4.isPlay != undefined ? param4.isPlay : true;
            param4.playFrame = param4.playFrame != undefined ? param4.playFrame : 0;
            this._goFrameDelay = param4;
         }
         else
         {
            this._goFrameDelay = null;
         }
         // 2026-12-03：人物包的帧标签脚本可能抛异常（佐助 frame536 的 getAttacker("bj") 为空）。
         // 不能让异常冒出 goFrame 把 doAction/doBisha 整段打断 —— 那会让动作状态已切换、MC 却没切过去。
         try
         {
            this._mc.gotoAndStop(param1);
         }
         catch(frameErr:Error)
         {
            this.logFrameError("gotoAndStop:" + param1, this._mc.currentFrame, frameErr);
         }
         this.renderChildren();
      }
      
      public function stopRenderMainAnimate() : void
      {
         this._renderMainAnimate = false;
      }
      
      public function resumeRenderMainAnimate() : void
      {
         this._renderMainAnimate = true;
      }
      
      public function checkFrame(param1:String) : Boolean
      {
         if(this._undefinedFrames.indexOf(param1) != -1)
         {
            return false;
         }
         if(MCUtils.hasFrameLabel(this._mc,param1))
         {
            return true;
         }
         this._undefinedFrames.push(param1);
         // 2026-10-30：同一帧名**全局**只报一次。
         // 原来按实例去重，换人/预初始化/重新加载会为同一个缺失帧各报一遍（一次切人刷 9 条）。
         // 缺帧是角色包自身的问题，引擎侧只需保留"哪个角色首个报缺"这条线索。
         if(!_loggedMissFrames[param1])
         {
            _loggedMissFrames[param1] = true;
            var _owner:String = Boolean(this._fighter) && Boolean(this._fighter.data) ? this._fighter.data.id : "?";
            Debugger.log("未找到帧：" + param1 + "（首个报缺角色：" + _owner + "，同名不再重复）");
         }
         return false;
      }
      
      public function getCurrentHitSprite() : Array
      {
         var _loc1_:int = 0;
         var _loc2_:DisplayObject = null;
         var _loc3_:Array = [];
         while(_loc1_ < this._mc.numChildren)
         {
            _loc2_ = this._mc.getChildAt(_loc1_);
            if(Boolean(_loc2_) && _loc2_.name.indexOf("atm") != -1)
            {
               _loc3_.push(_loc2_);
            }
            _loc1_++;
         }
         return _loc3_;
      }
      
      public function getCurrentBodyArea() : Rectangle
      {
         var _loc1_:Object = this._bodyAreaCache.getAreaByFrame(this._mc.currentFrame);
         if(Boolean(_loc1_))
         {
            return _loc1_.area;
         }
         return null;
      }
      
      public function getCurrentHitArea() : Array
      {
         return this._hitAreaCache.getAreaByFrame(this._mc.currentFrame) as Array;
      }
      
      public function getCheckHitRect(param1:String) : Rectangle
      {
         var _loc2_:DisplayObject = this._mc.getChildByName(param1);
         if(!_loc2_)
         {
            return null;
         }
         var _loc3_:Object = this._hitCheckAreaCache.getAreaByDisplay(_loc2_);
         if(Boolean(_loc3_))
         {
            return _loc3_.area;
         }
         var _loc4_:Rectangle = _loc2_.getBounds(this._fighterDisplay);
         this._hitCheckAreaCache.cacheAreaByDisplay(_loc2_,_loc4_);
         return _loc4_;
      }
      
      private function findBodyArea() : void
      {
         var _loc1_:Rectangle = null;
         if(!this._bodyAreaCache)
         {
            return;
         }
         if(this._bodyAreaCache.areaFrameDefined(this._mc.currentFrame))
         {
            return;
         }
         var _loc2_:Object = this._bodyAreaCache.getAreaByFrame(this._mc.currentFrame);
         if(_loc2_ != null)
         {
            return;
         }
         var _loc3_:DisplayObject = this._mc.getChildByName("bdmn");
         if(Boolean(_loc3_))
         {
            _loc2_ = this._bodyAreaCache.getAreaByDisplay(_loc3_);
            if(_loc2_ == null)
            {
               _loc1_ = _loc3_.getBounds(this._fighterDisplay);
               _loc2_ = this._bodyAreaCache.cacheAreaByDisplay(_loc3_,_loc1_);
            }
         }
         this._bodyAreaCache.cacheAreaByFrame(this._mc.currentFrame,_loc2_);
      }
      
      private function findHitArea() : void
      {
         var _loc1_:int = 0;
         var _loc2_:DisplayObject = null;
         var _loc3_:HitVO = null;
         var _loc4_:Object = null;
         var _loc5_:Rectangle = null;
         var _loc6_:Object = null;
         if(!this._hitAreaCache)
         {
            return;
         }
         if(this._hitAreaCache.areaFrameDefined(this._mc.currentFrame))
         {
            return;
         }
         var _loc7_:Object = this._hitAreaCache.getAreaByFrame(this._mc.currentFrame);
         if(_loc7_ != null)
         {
            return;
         }
         var _loc8_:FighterHitModel = this._fighter.getCtrler().hitModel;
         var _loc9_:Array = [];
         while(_loc1_ < this._mc.numChildren)
         {
            _loc2_ = this._mc.getChildAt(_loc1_);
            _loc3_ = _loc8_.getHitVOByDisplayName(_loc2_.name);
            if(!(_loc2_ == null || _loc3_ == null))
            {
               _loc4_ = this._hitAreaCache.getAreaByDisplay(_loc2_);
               if(_loc4_ == null)
               {
                  _loc5_ = _loc2_.getBounds(this._fighterDisplay);
                  _loc6_ = this._hitAreaCache.cacheAreaByDisplay(_loc2_,_loc5_,{"hitVO":_loc3_});
                  _loc9_.push(_loc6_);
               }
               else
               {
                  _loc9_.push(_loc4_);
               }
            }
            _loc1_++;
         }
         if(_loc9_.length < 1)
         {
            _loc9_ = null;
         }
         this._hitAreaCache.cacheAreaByFrame(this._mc.currentFrame,_loc9_);
      }
      
      public function playHurtFly(param1:Number, param2:Number, param3:Boolean = true) : void
      {
         if(param1 != 0)
         {
            this._fighter.direct = param1 > 0 ? -1 : 1;
         }
         if(param3)
         {
            this.goFrame("被打",false,0,{
               "name":"击飞",
               "delay":1,
               "isPlay":false
            });
         }
         else
         {
            this.goFrame("击飞",false);
         }
         if(param2 > 5)
         {
            this._hurtFlyFrame = 0;
            this._isHeavyDownAttack = true;
         }
         else
         {
            this._isHeavyDownAttack = false;
            this._hurtFlyFrame = 15;
         }
         this._fighter.setVelocity(param1,param2);
         this._fighter.setDamping(0,0.5);
         this._hurtFlyState = 1;
         this._hurtYMin = this._fighter.y;
         this._hitx = param1;
         this._hity = param2;
      }
      
      public function playHurtDown() : void
      {
         this.goFrame("击飞_弹",false,0,{
            "call":this.playHurtDown2,
            "delay":2
         });
         this._mcCtrler.effectCtrler.shake(0,2);
         this._mcCtrler.effectCtrler.hitFloor(1);
         this._fighter.setDamping(2);
      }
      
      private function playHurtDown2() : void
      {
         this.goFrame("击飞_倒",false);
         this._hurtDownFrame = 15;
         this._hurtFlyState = 4;
         this._mcCtrler.touchFloor();
         this._fighter.actionState = 23;
         FighterEventDispatcher.dispatchEvent(this._fighter,"HURT_DOWN");
      }
      
      public function stopHurtFly() : void
      {
         this._hurtFlyState = 0;
      }
      
      private function renderHurtFly() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         _loc1_ = NaN;
         _loc2_ = NaN;
         switch(this._hurtFlyState - 1)
         {
            case 0:
               if(--this._hurtFlyFrame <= 0 && !this._fighter.isInAir)
               {
                  this.goFrame("击飞_落");
                  this._hurtFlyState = 2;
               }
               if(this._hurtYMin > this._fighter.y)
               {
                  this._hurtYMin = this._fighter.y;
               }
               break;
            case 1:
               if(this._curFrameCount < 2)
               {
                  return;
               }
               if(this._isHeavyDownAttack)
               {
                  this._hurtDownFrame = 30;
                  this.goFrame("击飞_倒",false);
                  this._fighter.actionState = 23;
                  FighterEventDispatcher.dispatchEvent(this._fighter,"HURT_DOWN");
                  this._fighter.setDamping(4);
                  this._hurtFlyState = 4;
                  _loc1_ = this._fighter.y - this._hurtYMin;
                  _loc2_ = _loc1_ / 25 * (1 + this._hity * 0.1);
                  if(_loc2_ < 2)
                  {
                     _loc2_ = 2;
                  }
                  if(_loc2_ > 5)
                  {
                     _loc2_ = 5;
                  }
                  this._mcCtrler.effectCtrler.shake(0,_loc2_);
                  this._mcCtrler.effectCtrler.hitFloor(2);
               }
               else
               {
                  this.goFrame("击飞_弹",false);
                  _loc1_ = this._fighter.y - this._hurtYMin;
                  _loc2_ = _loc1_ / 25;
                  if(_loc2_ < 3)
                  {
                     _loc2_ = 3;
                  }
                  if(_loc2_ > 8)
                  {
                     _loc2_ = 8;
                  }
                  this._fighter.setVecY(-_loc2_);
                  this._hurtFlyState = 3;
                  this._fighter.actionState = 24;
                  if(_loc2_ < 0.5)
                  {
                     _loc2_ = 0.5;
                  }
                  if(_loc2_ > 3)
                  {
                     _loc2_ = 3;
                  }
                  this._mcCtrler.effectCtrler.shake(0,_loc2_);
                  this._mcCtrler.effectCtrler.hitFloor(0);
               }
               break;
            case 2:
               if(this._curFrameCount < 2)
               {
                  return;
               }
               if(this._fighter.isInAir)
               {
                  return;
               }
               this.goFrame("击飞_倒",false);
               this._fighter.setDamping(2);
               this._hurtDownFrame = 15;
               this._hurtFlyState = 4;
               this._mcCtrler.effectCtrler.shake(0,1);
               this._mcCtrler.effectCtrler.hitFloor(1);
               this._fighter.actionState = 23;
               FighterEventDispatcher.dispatchEvent(this._fighter,"HURT_DOWN");
               break;
            case 3:
               if(!this._fighter.isAlive)
               {
                  this._hurtFlyState = 0;
                  this._fighter.actionState = 30;
                  return;
               }
               if(--this._hurtDownFrame <= 0)
               {
                  // 2026-10-21 卡死修复：起身之后不再把状态交还给角色 SWF 的帧脚本。
                  // 原来这里是 goFrame("击飞_起",true) + _hurtFlyState = 0 就撒手，而
                  // _action.isHurtFlying 与 actionState(23/24) 全工程只有 FighterAction.clearState() 能清，
                  // 它只在 idle()/hurtResume() 里被调用。自制/移植人物包若「击飞_起」末帧没有
                  // parent.$mc_ctrler.idle()，角色就会永久停在起身姿态；更糟的是 render() 的早退顺序
                  // 是 isHurtFlying 优先于 isHurting，导致 renderHurt() 的两道安全网一次都不会执行。
                  if(this.checkFrame("击飞_起"))
                  {
                     this.goFrame("击飞_起",true);
                     this._hurtDownFrame = 12;
                     this._hurtFlyState = 5;
                  }
                  else
                  {
                     this._hurtFlyState = 0;
                     this._mcCtrler.hurtResume();
                  }
               }
               break;
            case 4:
               // 引擎兜底的起身收尾：给 SWF 播 12 帧起身动画，之后强制收状态。
               // 只在「仍处于倒地/弹地」时才收 —— 若角色 SWF 自己已调过 idle()（actionState 归 0），
               // 或这 12 帧内又被新的一次受击打断（actionState 21/22），都不应该再强行 idle。
               if(--this._hurtDownFrame <= 0)
               {
                  this._hurtFlyState = 0;
                  if(this._fighter.actionState == 23 || this._fighter.actionState == 24)
                  {
                     this._mcCtrler.hurtResume();
                  }
               }
         }
      }
      
      public function getHitRange(param1:String) : Rectangle
      {
         if(!this._hitRangeInited)
         {
            this.initHitRange();
            this._hitRangeInited = true;
         }
         return this._hitRangeObj[param1];
      }
      
      private function initHitRange() : void
      {
         var _loc3_:String = null;
         var _loc1_:DisplayObject = null;
         var _loc2_:MovieClip = this._mc.getChildByName("AImain") as MovieClip;
         _loc2_.gotoAndStop(2);
         this._hitRangeObj = {};
         for each(_loc3_ in FighterHitRange.getALL())
         {
            _loc1_ = _loc2_.getChildByName(_loc3_);
            if(Boolean(_loc1_))
            {
               this._hitRangeObj[_loc3_] = _loc1_.getBounds(this._fighterDisplay);
            }
         }
         _loc2_.gotoAndStop(1);
         _loc2_.visible = false;
      }
   }
}

