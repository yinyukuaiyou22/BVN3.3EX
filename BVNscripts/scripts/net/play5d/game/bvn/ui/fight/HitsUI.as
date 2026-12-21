package net.play5d.game.bvn.ui.fight
{
   import flash.display.DisplayObject;
   import flash.geom.*;
   import flash.text.TextField;
   import net.play5d.game.bvn.utils.*;

   /**
    * 连击数：B1 起 hits_num_mc 已从位图数字改成单帧文本，文本框塞进 ct 容器，
    * 保留原有 fadin/update/fadout 动效。定位沿用旧逻辑：数字右边缘固定在 45，
    * hits1 再整体左移保证左边缘不动。
    */
   public class HitsUI
   {
      private var _mc:*;

      private var _holder:DisplayObject;

      private var _txt:TextField;

      private var _isShow:Boolean;

      private var _orgPos:Point;

      public function HitsUI(param1:*)
      {
         super();
         this._mc = param1;
         var _loc2_:Class = ResUtils.I.getItemClass(ResUtils.I.fight,"hits_num_mc");
         if(_loc2_)
         {
            this._holder = new _loc2_();
            this._txt = this._holder.txt;
            this._mc.ct.addChild(this._holder);
         }
         this._orgPos = new Point(param1.x,param1.y);
      }

      public function destory() : void
      {
         if(Boolean(this._holder) && Boolean(this._mc))
         {
            try
            {
               this._mc.ct.removeChild(this._holder);
            }
            catch(e:Error)
            {
            }
         }
         this._holder = null;
         this._txt = null;
         if(Boolean(this._mc))
         {
            this._mc = null;
         }
         this._orgPos = null;
      }

      public function show(param1:int) : void
      {
         var _loc3_:Number = 45;
         if(this._txt)
         {
            this._txt.text = String(param1);
            _loc3_ = 45 - this._txt.textWidth;
            this._txt.x = _loc3_;
         }
         if(this._mc.name == "hits1")
         {
            this._mc.x = this._orgPos.x - _loc3_;
         }
         if(this._isShow)
         {
            this._mc.gotoAndPlay("update");
            return;
         }
         this._isShow = true;
         this._mc.gotoAndPlay("fadin");
      }

      public function hide() : void
      {
         if(!this._isShow)
         {
            return;
         }
         this._isShow = false;
         this._mc.gotoAndPlay("fadout");
      }
   }
}
