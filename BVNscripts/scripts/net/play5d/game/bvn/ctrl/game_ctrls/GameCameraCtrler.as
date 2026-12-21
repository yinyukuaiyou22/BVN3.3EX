package net.play5d.game.bvn.ctrl.game_ctrls
{
   import flash.display.DisplayObject;
   import flash.geom.*;
   import net.play5d.game.bvn.state.GameCamera;
   
   /**
    * 游戏镜头控制器。
    *
    * 移植自 3.9 官方 GameCameraCtrler（只做门面，不含任何策略）：
    * 镜头实例仍由 GameState 持有，这里只提供一组语义化读写接口，
    * 让「谁在动镜头」这件事有统一的入口，而不是到处直接摸 GameState.camera。
    *
    * 角色级子类见 fighter/ctrler/FighterCameraCtrler（focusSelf / focusTarget）。
    */
   public class GameCameraCtrler
   {
      
      private var _camera:GameCamera;
      
      public function GameCameraCtrler(param1:GameCamera)
      {
         super();
         this.setCamera(param1);
      }
      
      /**
       * 设置镜头实例。角色是在 initFight 之前就建好的，那时镜头还不存在，
       * 所以这里必须允许后补（setCamera）。
       */
      public function setCamera(param1:GameCamera) : void
      {
         this._camera = param1;
      }
      
      public function getCamera() : GameCamera
      {
         return this._camera;
      }
      
      /**
       * 销毁。param1=true 时连镜头实例一起销毁。
       */
      public function destory(param1:Boolean = false) : void
      {
         if(param1 && Boolean(this._camera))
         {
            this._camera.destory();
            this._camera = null;
         }
      }
      
      /**
       * 设置镜头的缓动速度
       */
      public function setTweenSpd(param1:int) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.tweenSpd = param1;
      }
      
      public function getTweenSpd() : int
      {
         return this._camera ? this._camera.tweenSpd : 0;
      }
      
      /**
       * 设置镜头显示场景大小
       */
      public function setStageSize(param1:Point) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.stageSize = param1;
      }
      
      /**
       * 设置焦点是否跟随 X 轴
       */
      public function setFocusX(param1:Boolean = true) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.focusX = param1;
      }
      
      /**
       * 设置焦点是否跟随 Y 轴
       */
      public function setFocusY(param1:Boolean = false) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.focusY = param1;
      }
      
      /**
       * 设置焦点的 X 坐标偏移
       */
      public function setOffsetX(param1:Number = 0) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.offsetX = param1;
      }
      
      /**
       * 设置焦点的 Y 坐标偏移
       */
      public function setOffsetY(param1:Number = 0) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.offsetY = param1;
      }
      
      /**
       * 设置镜头是否自动缩放
       */
      public function setAutoZoom(param1:Boolean = false) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.autoZoom = param1;
      }
      
      /**
       * 设置镜头自动缩放的最小比例
       */
      public function setAutoZoomMin(param1:Number = 1) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.autoZoomMin = param1;
      }
      
      public function getAutoZoomMin() : Number
      {
         return this._camera ? this._camera.autoZoomMin : 1;
      }
      
      /**
       * 设置镜头自动缩放的最大比例
       */
      public function setAutoZoomMax(param1:Number = 3) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.autoZoomMax = param1;
      }
      
      /**
       * 获取屏幕矩形
       */
      public function getScreenRect(param1:Boolean = false) : Rectangle
      {
         return this._camera ? this._camera.getScreenRect(param1) : null;
      }
      
      /**
       * 立即更新镜头
       */
      public function updateNow() : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.updateNow();
      }
      
      /**
       * 设置场景边界
       */
      public function setStageBounds(param1:Rectangle = null) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.setStageBounds(param1);
      }
      
      /**
       * 通过显示对象设置场景大小
       */
      public function setStageSizeFromDisplay(param1:DisplayObject) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.setStageSizeFromDisplay(param1);
      }
      
      /**
       * 获取镜头缩放倍数
       */
      public function getZoom(param1:Boolean = false) : Number
      {
         return this._camera ? this._camera.getZoom(param1) : 1;
      }
      
      /**
       * 设置镜头缩放倍数
       */
      public function setZoom(param1:Number) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.setZoom(param1);
      }
      
      /**
       * 镜头聚焦。
       * param1 可以是显示对象数组，也可以是单个显示对象。
       * param2 = true 表示立即生效（不补间）。
       */
      public function focus(param1:Object, param2:Boolean = false) : void
      {
         if(!this._camera || !param1)
         {
            return;
         }
         var _loc2_:Array = param1 is Array ? param1 as Array : [param1];
         if(!_loc2_ || _loc2_.length == 0)
         {
            return;
         }
         this._camera.focus(_loc2_,param2);
      }
      
      /**
       * 镜头移动
       */
      public function move(param1:Number, param2:Number) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.move(param1,param2);
      }
      
      /**
       * 镜头移动到中心
       */
      public function moveCenter() : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.moveCenter();
      }
      
      /**
       * 设置镜头 X 坐标
       */
      public function setX(param1:Number) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.setX(param1);
      }
      
      /**
       * 设置镜头 Y 坐标
       */
      public function setY(param1:Number) : void
      {
         if(!this._camera)
         {
            return;
         }
         this._camera.setY(param1);
      }
   }
}
