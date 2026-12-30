package net.play5d.game.bvn.fighter.models
{
   import flash.geom.Rectangle;
   import net.play5d.game.bvn.interfaces.IGameSprite;
   import net.play5d.kyo.utils.*;
   
   public class HitVO
   {
      
      public var id:String;
      
      public var owner:IGameSprite;
      
      public var power:Number = 0;
      
      public var powerRate:Number = 1;
      
      public var hitType:int = 1;
      
      public var isBreakDef:Boolean = false;
      
      public var hitx:Number = 0;
      
      public var hity:Number = 0;
      
      public var hurtTime:Number = 300;
      
      public var hurtType:int = 0;
      
      public var checkDirect:Boolean = true;
      
      /**
       * 命中时把镜头拉到被击者身上（3.9 官方 HitVO.focusTarget）。
       * 角色包在 defineAction(name, params) 里写 focusTarget:true 即可生效；
       * 镜头会在该次时停（freeze）结束时由 EffectCtrl 收回。
       */
      public var focusTarget:Boolean = false;
      
      public var currentArea:Rectangle;
      
      private var _cloneKey:Array = ["id","owner","power","powerRate","hitType","isBreakDef","hitx","hity","hurtTime","hurtType","currentArea","checkDirect","focusTarget"];
      
      public function HitVO(param1:Object = null)
      {
         super();
         if(Boolean(param1))
         {
            KyoUtils.setValueByObject(this,param1);
         }
         if(this.hitType == 1)
         {
            if(this.hurtTime < 100)
            {
               this.hurtTime = 100;
            }
         }
      }
      
      public function clone() : HitVO
      {
         var _loc1_:HitVO = new HitVO();
         KyoUtils.cloneValue(_loc1_,this,this._cloneKey);
         return _loc1_;
      }
      
      public function isBisha() : Boolean
      {
         if(this.id == null)
         {
            return false;
         }
         return this.id.indexOf("bs") != -1 || this.id.indexOf("sbs") != -1 || this.id.indexOf("cbs") != -1 || this.id.indexOf("kbs") != -1;
      }
      
      public function isCatch() : Boolean
      {
         return this.hitType == 11 && this.isBreakDef;
      }
      
      public function getDamage() : int
      {
         return this.power * this.powerRate;
      }
   }
}

