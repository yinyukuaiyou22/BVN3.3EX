package net.play5d.game.bvn.fighter.ctrler
{
   import net.play5d.game.bvn.ctrl.game_ctrls.GameCameraCtrler;
   import net.play5d.game.bvn.fighter.Assister;
   import net.play5d.game.bvn.fighter.FighterMain;
   import net.play5d.game.bvn.interfaces.IGameSprite;
   import net.play5d.game.bvn.state.GameCamera;
   
   /**
    * 角色镜头控制器。
    *
    * 移植自 3.9 官方 FighterCameraCtrler。
    * 作用是给角色包一条「正路」去操作镜头：
    *   parent.$fighter_ctrler.getCameraCtrler().focusSelf();   // 聚焦自己
    *   parent.$fighter_ctrler.getCameraCtrler().focusTarget(); // 聚焦对手
    * 以前角色包只能裸调 GameState.camera.focus()，镜头拉了没人管（见 GameCameraFocusWatch）。
    *
    * 角色是在镜头创建（initFight -> initCamera）之前建好的，所以这里的
    * camera 一开始是 null，之后由 GameState 回填（setCamera）。
    */
   public class FighterCameraCtrler extends GameCameraCtrler
   {
      
      private var _target:IGameSprite;
      
      public function FighterCameraCtrler(param1:GameCamera)
      {
         super(param1);
      }
      
      public function setTarget(param1:IGameSprite) : void
      {
         this._target = param1;
      }
      
      public function getTarget() : IGameSprite
      {
         return this._target;
      }
      
      /**
       * 镜头聚焦。
       * param1 可以是 IGameSprite、IGameSprite 数组，单个或数组都行；
       * 内部统一转成显示对象再交给镜头。
       */
      override public function focus(param1:Object, param2:Boolean = false) : void
      {
         if(!param1)
         {
            return;
         }
         var _loc2_:Array = param1 is Array ? param1 as Array : [param1];
         if(!_loc2_ || _loc2_.length == 0)
         {
            return;
         }
         var _loc3_:Array = [];
         var _loc4_:int = 0;
         while(_loc4_ < _loc2_.length)
         {
            var _loc5_:IGameSprite = _loc2_[_loc4_] as IGameSprite;
            if(Boolean(_loc5_))
            {
               _loc3_.push(_loc5_.getDisplay());
            }
            _loc4_++;
         }
         if(_loc3_.length == 0)
         {
            return;
         }
         super.focus(_loc3_,param2);
      }
      
      /**
       * 镜头聚焦自身
       */
      public function focusSelf(param1:Boolean = false) : void
      {
         this.focus(this._target,param1);
      }
      
      /**
       * 镜头聚焦对手
       */
      public function focusTarget(param1:Boolean = false) : void
      {
         var _loc2_:IGameSprite = null;
         if(this._target is FighterMain)
         {
            _loc2_ = (this._target as FighterMain).getCurrentTarget();
         }
         else if(this._target is Assister)
         {
            var _loc3_:FighterMain = (this._target as Assister).getOwner() as FighterMain;
            if(Boolean(_loc3_))
            {
               _loc2_ = _loc3_.getCurrentTarget();
            }
         }
         this.focus(_loc2_,param1);
      }
   }
}
