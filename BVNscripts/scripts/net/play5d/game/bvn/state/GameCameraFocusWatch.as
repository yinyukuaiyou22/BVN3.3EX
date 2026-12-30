package net.play5d.game.bvn.state
{
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import net.play5d.game.bvn.Debugger;

    /**
    * GameCameraFocusWatch —— 引擎必杀特写镜头的撤销看门狗。
    *
    * 只管「引擎发起的必杀/完凯特写」（GameState.cameraFocusBisha，owner = FOCUS_OWNER_BISHA）。
    * 人物包自己摆的镜头不在范围内 —— 那套 camera.focus()/setZoom()/endBisha() 的
    * 约定是角色包 API 的一部分，由角色包自己收。
    *
    * 为什么还需要它：
    *   引擎的必杀聚焦（cameraFocusBisha）如果对应的 endBisha 没被调到
    *   （人物包漏写、或中途被打断），镜头就会永久停在特写倍率上。
    *
    * 判据（任一成立即撤销；判定全部集中在本类，不散到各个调用点）：
    *   1) 特写目标已离开显示列表
    *   2) 目标 MC 的帧标签已经离开「起始标签族」（角色自己切回站立/走/跳）
    *   3) 聚焦时黑幕是开着的，现在黑幕已被移除（必杀演出结束）
    *   4) 硬超时
    *
    * 「标签切换」「黑幕」两条都是**一次性**的，撤销后不重复抖。
    */
   public class GameCameraFocusWatch
   {
      
      /** 总开关（真机排查时可临时关掉） */
      public static var ENABLED:Boolean = true;
      
      /** 必杀类锁定的上限：30fps × 12s */
      public static var MAX_FRAMES_BISHA:int = 360;
      
      /** 纯外部特写（无黑幕、非必杀标签）的上限：30fps × 20s。
       *  放这么长是因为「ult」这类长演出（东海帝王 612→1101 约 12.6 秒）中间没有标签变化，
       *  靠标签判据兜不住，只能靠足够长的保险丝；真正收尾仍由标签变化触发。 */
      public static var MAX_FRAMES_EXTERNAL:int = 600;
      
      /** 帧标签离开起始族后，连续多少帧才认定「确实切走了」 */
      public static var LABEL_LEFT_HOLD:int = 6;
      
      /** 黑幕消失后连续多少帧才认定「确实关了」 */
      public static var BLACK_GONE_HOLD:int = 2;
      
      /** 释放后冷却帧数，避免角色包每帧重设 focus 造成抖动 */
      public static var RELEASE_COOLDOWN:int = 20;
      
      /** 帧标签里只要含下列词，就算「必杀族」 */
      private static const BISHA_KEYS:Array = ["必杀","必殺","奥义","奧義","绝招","絕招","超杀","超殺","bisha","Bisha","BISHA"];
      
      private var _camera:GameCamera;
      
      private var _onRelease:Function;
      
      private var _blackProbe:Function;
      
      private var _cooldown:int = 0;
      
      /**
       * 同一次锁定里「帧标签切换」判据是否已经用过。用过就不再重复撤销，
       * 免得角色包把镜头拉回来时每冷却一帧抖一次。
       */
      private var _labelReleased:Boolean = false;
      
      private var _target:DisplayObject;
      
      private var _startLabel:String;
      
      private var _lastLabel:String;
      
      private var _labelLeft:int = 0;
      
      private var _blackWasOn:Boolean = false;
      
      private var _blackGone:int = 0;
      
      private var _frames:int = 0;
      
      public function GameCameraFocusWatch(param1:GameCamera, param2:Function, param3:Function = null)
      {
         super();
         this._camera = param1;
         this._onRelease = param2;
         this._blackProbe = param3;
      }
      
      public function destory() : void
      {
         this._camera = null;
         this._onRelease = null;
         this._blackProbe = null;
         this._target = null;
      }
      
      public function tick() : void
      {
         if(!ENABLED || !this._camera || this._onRelease == null)
         {
            return;
         }
         if(this._cooldown > 0)
         {
            --this._cooldown;
            if(!this._camera.isSingleFocus)
            {
               this.resetState();
            }
            return;
         }
         if(!this._camera.isSingleFocus)
         {
            this.resetState();
            return;
         }
         // 只接管「引擎发起的必杀特写」（owner = FOCUS_OWNER_BISHA）。
         // 人物包自己摆的镜头（owner 为 null）是角色包 API 的一部分：
         //   camera.focus([...]) / setZoom / setX / setY 摆位，
         //   parent.$effect_ctrler.endBisha() 或 cameraResume() 收回。
         // 那套约定不能抢，所以这里一律不碰。
         if(this._camera.focusOwner != GameCamera.FOCUS_OWNER_BISHA)
         {
            this.resetState();
            return;
         }
         var _loc1_:DisplayObject = this._camera.focusTarget;
         if(_loc1_ == null)
         {
            return;
         }
         if(_loc1_ != this._target)
         {
            this.bind(_loc1_);
         }
         ++this._frames;
         if(_loc1_.parent == null)
         {
            this.release("目标已离场");
            return;
         }
         var _loc2_:String = this.readLabel(_loc1_);
         if(_loc2_ != null && _loc2_ != this._lastLabel)
         {
            if(this.sameGroup(_loc2_,this._startLabel))
            {
               this._lastLabel = _loc2_;
               this._labelLeft = 0;
            }
            else if(!this._labelReleased)
            {
               if(++this._labelLeft >= LABEL_LEFT_HOLD)
               {
                  // 同一次锁定里只用「标签切换」撤销一次。撤销后镜头多半会被角色包
                  // 立刻重新拉回来，若不设这个标记就会每冷却一帧抖一次。
                  this._labelReleased = true;
                  this.release("帧标签已切换：" + this._lastLabel + " → " + _loc2_);
                  return;
               }
            }
            else
            {
               this._labelLeft = 0;
            }
         }
         else
         {
            this._labelLeft = 0;
         }
         if(this._blackWasOn)
         {
            if(this.isBlackOn())
            {
               this._blackGone = 0;
            }
            else if(++this._blackGone >= BLACK_GONE_HOLD)
            {
               // 黑幕判据同样一次性，用完就关掉，避免冷却结束后反复撤销。
               this._blackWasOn = false;
               this._blackGone = 0;
               this.release("必杀黑幕已结束");
               return;
            }
         }
         var _loc3_:int = this.isBishaLabel(this._startLabel) || this._blackWasOn ? MAX_FRAMES_BISHA : MAX_FRAMES_EXTERNAL;
         if(this._frames > _loc3_)
         {
            this.release("锁定超时 " + this._frames + " 帧");
         }
      }
      
      private function bind(param1:DisplayObject) : void
      {
         this._target = param1;
         this._startLabel = this.readLabel(param1);
         this._lastLabel = this._startLabel;
         this._labelLeft = 0;
         this._labelReleased = false;
         this._blackWasOn = this.isBlackOn();
         this._blackGone = 0;
         this._frames = 0;
      }
      
      private function release(param1:String) : void
      {
         this._cooldown = RELEASE_COOLDOWN;
         // _target 刻意保留：撤销后角色包若又把镜头拉回同一个目标，不该重新武装
         // 「标签切换」判据（否则每冷却一帧抖一次）；换目标时 bind() 会重新武装。
         this._frames = 0;
         Debugger.log("[CameraWatch] 撤销特写镜头：" + param1);
         var _loc2_:Function = this._onRelease;
         try
         {
            _loc2_();
         }
         catch(e:Error)
         {
            Debugger.warn("[CameraWatch] 撤销回调异常：" + e);
         }
      }
      
      private function resetState() : void
      {
         this._target = null;
         this._startLabel = null;
         this._lastLabel = null;
         this._labelLeft = 0;
         this._labelReleased = false;
         this._blackWasOn = false;
         this._blackGone = 0;
         this._frames = 0;
      }
      
      private function readLabel(param1:DisplayObject) : String
      {
         var _loc2_:MovieClip = param1 as MovieClip;
         if(!_loc2_)
         {
            return null;
         }
         try
         {
            return _loc2_.currentLabel;
         }
         catch(e:Error)
         {
            return null;
         }
         return null;
      }
      
      private function sameGroup(param1:String, param2:String) : Boolean
      {
         if(param1 == null || param2 == null)
         {
            return false;
         }
         if(param1 == param2)
         {
            return true;
         }
         return this.isBishaLabel(param1) && this.isBishaLabel(param2);
      }
      
      private function isBishaLabel(param1:String) : Boolean
      {
         if(!param1)
         {
            return false;
         }
         var _loc2_:int = 0;
         while(_loc2_ < BISHA_KEYS.length)
         {
            if(param1.indexOf(BISHA_KEYS[_loc2_]) != -1)
            {
               return true;
            }
            _loc2_++;
         }
         return false;
      }
      
      private function isBlackOn() : Boolean
      {
         if(this._blackProbe == null)
         {
            return false;
         }
         try
         {
            return Boolean(this._blackProbe());
         }
         catch(e:Error)
         {
            return false;
         }
         return false;
      }
   }
}
