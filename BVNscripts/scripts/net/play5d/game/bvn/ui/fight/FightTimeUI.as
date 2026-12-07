package net.play5d.game.bvn.ui.fight
{
   import flash.display.DisplayObject;
   import flash.text.TextField;
   import flash.text.TextFormat;
   import net.play5d.game.bvn.ctrl.game_ctrls.*;
   import net.play5d.game.bvn.utils.*;

   /**
    * 计时器：B1 起改用嵌入字体的文本框（time_txtmc 已从位图数字改成单帧文本）。
    * 文本框挂在 timemc 里；BITMAP_UI 模式下 FightBar.initBitmapUI() 会把 timeUI
    * 移出静态快照，避免数字被烘死。
    */
   public class FightTimeUI
   {
      private var _ui:*;

      private var _holder:DisplayObject;

      private var _txt:TextField;

      private var _renderTime:Boolean;

      private var _lastValue:int = -1;

      /**
       * hpbarmc 跳到 fadin_fin 时 timemc 会变成新实例；构造期拿到的旧实例已脱离舞台，
       * 文本会跟着消失。这里把引用换到当前实例，再把文本挂进去。
       */
      public function rebindUI(param1:*) : void
      {
         if(!param1 || param1 == this._ui)
         {
            return;
         }
         this._ui = param1;
         this.attach();
      }

      public function FightTimeUI(param1:*)
      {
         super();
         this._ui = param1;
         this._txt = this.createText();
         var _loc3_:int = int(GameCtrl.I.gameRunData.gameTimeMax);
         if(_loc3_ == -1)
         {
            // 无限时：六边形里直接写 Courier 的 ∞，不再叠旧的 43x27「无限时.png」。
            this._renderTime = false;
            if(Boolean(this._ui.wuxian))
            {
               this._ui.wuxian.visible = false;
            }
            if(this._txt)
            {
               // ∞(U+221E) 不在嵌入 Courier 的 embedRanges 里，会渲染成空白；
               // 无限时改用设备字体（_sans）来画 ∞。
               var _loc4_:TextFormat = this._txt.getTextFormat();
               _loc4_.font = "_sans";
               _loc4_.align = "center";
               _loc4_.size = 26;
               this._txt.embedFonts = false;
               this._txt.defaultTextFormat = _loc4_;
               this._txt.setTextFormat(_loc4_);
               this._txt.visible = true;
               this._txt.text = "∞";
            }
         }
         else
         {
            this._renderTime = true;
            this._ui.wuxian.visible = false;
            if(this._txt)
            {
               this._txt.visible = true;
            }
            this.setTime(_loc3_);
         }
      }

      private function createText() : TextField
      {
         var _loc1_:Class = ResUtils.I.getItemClass(ResUtils.I.fight,"time_txtmc");
         if(!_loc1_)
         {
            return null;
         }
         this._holder = new _loc1_();
         var _loc3_:TextField = this._holder.txt;
         if(!_loc3_)
         {
            // 旧版导出会把文本框实例名丢掉；名字取不到时按类型扫一遍 holder。
            var _loc5_:int = 0;
            while(_loc5_ < this._holder.numChildren)
            {
               var _loc6_:DisplayObject = this._holder.getChildAt(_loc5_);
               if(_loc6_ is TextField)
               {
                  _loc3_ = _loc6_ as TextField;
                  break;
               }
               _loc5_++;
            }
         }
         if(!_loc3_)
         {
            return null;
         }
         // XFL 里的 alignment=center 在运行时 set.text 后不一定保留，这里显式再设一次，
         // 否则个位数会贴到文本框右缘、被六边形边框挡住，看起来像「计时器没数字」。
         var _loc4_:TextFormat = _loc3_.getTextFormat();
         _loc4_.align = "center";
         _loc3_.defaultTextFormat = _loc4_;
         _loc3_.setTextFormat(_loc4_);
         this._ui.addChild(this._holder);
         return _loc3_;
      }

      /**
       * hpbar_mc 播到 fadin_fin 帧时 timemc 会换成新实例，旧实例里的文本随之脱离舞台。
       * 取 timeUI 或渲染时把文本重新挂回当前实例，否则新实例里的占位符会被烘进静态位图。
       */
      private function attach() : void
      {
         if(!this._holder || !this._ui)
         {
            return;
         }
         if(this._holder.parent != this._ui)
         {
            this._ui.addChild(this._holder);
         }
         this._holder.x = 0;
         this._holder.y = 0;
      }

      private function setTime(param1:int) : void
      {
         if(!this._txt || param1 == this._lastValue)
         {
            return;
         }
         this._lastValue = param1;
         this._txt.text = String(param1);
      }

      public function get timeUI() : DisplayObject
      {
         this.attach();
         return this._txt;
      }

      public function render() : void
      {
         if(!this._renderTime)
         {
            return;
         }
         this.attach();
         this.setTime(int(GameCtrl.I.gameRunData.gameTime));
      }
   }
}
