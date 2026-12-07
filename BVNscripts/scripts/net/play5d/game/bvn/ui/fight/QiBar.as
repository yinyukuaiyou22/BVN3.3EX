package net.play5d.game.bvn.ui.fight
{
   import flash.display.Bitmap;
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import flash.events.Event;
   import flash.text.TextField;
   import flash.geom.*;
   import net.play5d.game.bvn.ctrl.*;
   import net.play5d.game.bvn.data.FighterVO;
   import net.play5d.game.bvn.fighter.Assister;
   import net.play5d.game.bvn.fighter.FighterMain;
   import net.play5d.game.bvn.ui.*;
   import net.play5d.game.bvn.ui.UIUtils;
   import net.play5d.kyo.utils.*;
   
   public class QiBar
   {
      
      private var _ui:*;
      
      private var _fighter:FighterMain;
      
      private var _bar:InsBar;
      
      private var _fzBar:InsFzBar;
      
      private var _fzReadyMc:MovieClip;
      
      private var _qiRate:Number = 0;
      
      private var _fzRate:Number = 0;
      
      private var _orgPose:Point;
      
      private var _tweenSpd:Number = 0.5;
      
      private var _moveFin:Boolean = true;
      
      private var _moveType:int = 0;
      
      private var _isFadIn:Boolean;
      
      private var _isRenderAnimate:Boolean;
      
      private var _faceBp:Bitmap;
      
      public function QiBar(param1:*)
      {
         super();
         this._ui = param1;
         this._bar = new InsBar(this._ui.barmc);
         this._fzBar = new InsFzBar(this._ui.fzqibar);
         this._fzReadyMc = this._ui.readymc;
         this._orgPose = new Point(this._ui.x,this._ui.y);
         this._ui.addEventListener("complete",this.uiPlayComplete);
         if(GameUI.BITMAP_UI)
         {
            this._ui.gotoAndStop("fadin_fin");
            this._ui.visible = false;
         }
         this.setupLabels();
      }

      /**
       * 「气」「耐」标签是 DOMDynamicText：字体走 UIUtils.LOCK_FONT；放在元件24 内，
       * P2 整个单元镜像时文字会反，这里把标签自身再镜像一次并把 x 补回原宽，保持位置不变。
       */
      private var _labelBase:Object;

      private function setupLabels() : void
      {
         this._labelBase = {};
         this.applyLabel("qiLabel","气",22);
         
      }

      private function applyLabel(param1:String, param2:String, param3:Number) : void
      {
         var _loc4_:TextField = this._ui ? this._ui[param1] as TextField : null;
         if(!_loc4_)
         {
            return;
         }
         this._labelBase[param1] = _loc4_.x;
         UIUtils.formatText(_loc4_,{"size":11,"color":15261912,"align":"center"});
         _loc4_.text = param2;
         _loc4_.selectable = false;
         _loc4_.mouseEnabled = false;
         // XFL 里 a=-1 的实例，Flash 可能把 scaleX 读成 +1（分解成 rotation=180）。
         // 与 FighterHpBar.applyMirror 一样，只认局部矩阵的 a 分量。
         var _loc5_:Boolean = this._ui.transform.matrix.a < 0;
         _loc4_.scaleX = _loc5_ ? -1 : 1;
         _loc4_.x = _loc5_ ? Number(this._labelBase[param1]) + param3 : Number(this._labelBase[param1]);
      }
      
      public function destory() : void
      {
         if(Boolean(this._ui))
         {
            this._ui.removeEventListener("complete",this.uiPlayComplete);
            this._ui.gotoAndStop("destory");
            this._ui = null;
         }
         if(Boolean(this._faceBp))
         {
            this._faceBp.bitmapData.dispose();
            this._faceBp = null;
         }
         this._fighter = null;
      }
      
      private function uiPlayComplete(param1:Event) : void
      {
         if(this._isFadIn)
         {
            this._ui.visible = true;
            this.setCacheBitmap(true);
         }
         else
         {
            this._ui.visible = false;
         }
      }
      
      public function setFighter(param1:FighterMain, param2:Assister = null) : void
      {
         this._fighter = param1;
         var _loc3_:FighterVO = null;
         if(Boolean(param2) && Boolean(param2.data))
         {
            _loc3_ = param2.data;
         }
         this.setFaceData(_loc3_);
      }
      
      /**
       * 设置气条左侧那个小头像（原本画召唤辅助的头像）。
       * param1 = null 表示只清空不画。
       *
       * 必须幂等：换人模式每切一次都会重绑一次 FightUI，原实现每次 addChild 新位图、
       * 且 facemc.ct 里的头像也不清，重复调用会在 HUD 上层层堆叠（内存 + 显示错乱）。
       */
      public function setFaceData(param1:FighterVO) : void
      {
         if(!this._ui || !this._ui.facemc)
         {
            return;
         }
         var _loc2_:* = this._ui.facemc.ct;
         while(_loc2_.numChildren > 0)
         {
            _loc2_.removeChildAt(0);
         }
         if(Boolean(this._faceBp))
         {
            try
            {
               if(this._faceBp.parent) this._faceBp.parent.removeChild(this._faceBp);
            }
            catch(e:Error)
            {
            }
            if(Boolean(this._faceBp.bitmapData)) this._faceBp.bitmapData.dispose();
            this._faceBp = null;
         }
         if(Boolean(param1))
         {
            // 新徽章只有 12x12 头像窗（旧版是 54x37 大框），必须把头像缩到窗内，
            // 否则 50x50 的原图会被裁成中间一块肤色。
            var _loc3_:DisplayObject = AssetManager.I.getFighterFace(param1, new Point(12,12));
            if(Boolean(_loc3_))
            {
               _loc2_.addChild(_loc3_);
            }
         }
         if(GameUI.BITMAP_UI)
         {
            this._faceBp = KyoUtils.drawDisplay(this._ui.facemc);
            this._ui.addChild(this._faceBp);
            this._faceBp.x = this._ui.facemc.x;
            this._faceBp.y = this._ui.facemc.y;
            try
            {
               this._ui.removeChild(this._ui.facemc);
            }
            catch(e2:Error)
            {
            }
            if(Boolean(this._ui.readymc) && !this._ui.readymc.parent)
            {
               this._ui.addChild(this._ui.readymc);
            }
         }
      }
      
      private function setCacheBitmap(param1:Boolean) : void
      {
         if(GameUI.BITMAP_UI)
         {
            return;
         }
         this._ui.facemc.cacheAsBitmap = param1;
      }
      
      public function setDirect(param1:int) : void
      {
         this._bar.setDirect(param1);
         this._fzReadyMc.mc.scaleX = param1 > 0 ? 1 : -1;
      }
      
      public function render() : void
      {
         this._qiRate = this._fighter.qi / 100;
         if(this._qiRate > 3)
         {
            this._qiRate = 3;
         }
         var _loc1_:Number = Number(this._bar.getProcess());
         var _loc2_:Number = this._qiRate - _loc1_;
         if(Math.abs(_loc2_) < 0.01)
         {
            this._bar.setProcess(this._qiRate);
         }
         else
         {
            this._bar.setProcess(_loc1_ + _loc2_ * 0.4);
         }
         this._fzBar.setProcess(this._fighter.fzqi / 100);
         var _loc3_:* = this._fzBar.getProcess() >= 1;
         if(this._fzReadyMc)
         {
            this._fzReadyMc.visible = true;
            if(this._fzReadyMc.mc)
            {
               this._fzReadyMc.mc.gotoAndStop(Boolean(_loc3_)?2:1);
            }
         }
      }
      
      public function renderAnimate() : void
      {
         if(!this._isRenderAnimate)
         {
            return;
         }
         var _loc1_:String = this._ui.currentFrameLabel;
         if(_loc1_ == "fadin_fin" || _loc1_ == "fadout_fin")
         {
            this._isRenderAnimate = false;
            return;
         }
         this._ui.nextFrame();
      }
      
      public function fadIn(param1:Boolean = true) : void
      {
         if(this._isFadIn)
         {
            return;
         }
         this._isFadIn = true;
         this._ui.visible = true;
         if(GameUI.BITMAP_UI)
         {
            return;
         }
         if(param1)
         {
            this.setCacheBitmap(false);
            this._ui.gotoAndStop("fadin");
            this._isRenderAnimate = true;
         }
         else
         {
            this._ui.gotoAndStop("fadin_fin");
            this.setCacheBitmap(true);
         }
      }
      
      public function fadOut(param1:Boolean = true) : void
      {
         if(!this._isFadIn)
         {
            return;
         }
         this._isFadIn = false;
         if(GameUI.BITMAP_UI)
         {
            this._ui.visible = false;
            return;
         }
         if(param1)
         {
            this._ui.gotoAndStop("fadout");
            this._isRenderAnimate = true;
            this.setCacheBitmap(false);
         }
         else
         {
            this._ui.visible = false;
         }
      }
      
      public function moveTo(param1:Number, param2:Number, param3:Number) : void
      {
         if(this._moveType == 1)
         {
            if(this._moveFin)
            {
               return;
            }
         }
         else
         {
            this._moveType = 1;
            this._moveFin = false;
         }
         this.moving(param1,param2,param3);
      }
      
      public function moveResume() : void
      {
         if(this._moveType == 0)
         {
            if(this._moveFin)
            {
               return;
            }
         }
         else
         {
            this._moveType = 0;
            this._moveFin = false;
         }
         this.moving(this._orgPose.x,this._orgPose.y,1);
      }
      
      private function moving(param1:Number, param2:Number, param3:Number) : void
      {
         if(Math.abs(param1 - this._ui.x) < 2 && Math.abs(param2 - this._ui.y) < 2 && Math.abs(param3 - this._ui.scaleX) < 0.2)
         {
            this._ui.x = param1;
            this._ui.y = param2;
            this._ui.scaleX = this._ui.scaleY = param3;
            this._moveFin = true;
         }
         this._ui.x += (param1 - this._ui.x) * this._tweenSpd;
         this._ui.y += (param2 - this._ui.y) * this._tweenSpd;
         this._ui.scaleX += (param3 - this._ui.scaleX) * this._tweenSpd;
         this._ui.scaleY = this._ui.scaleX;
      }
      
      public function setPosAndScale(param1:Number, param2:Number, param3:Number) : void
      {
         this._ui.x = param1;
         this._ui.y = param2;
         this._ui.scaleX = param3;
         this._ui.scaleY = param3;
      }
   }
}

import flash.display.DisplayObject;
import flash.geom.*;

class InsBar
{
   
   private var _ui:*;
   
   private var _process:Number = 0;
   
   public function InsBar(param1:*)
   {
      super();
      this._ui = param1;
      this.setProcess(0);
   }
   
   public function get ui() : DisplayObject
   {
      return this._ui;
   }
   
   public function getProcess() : Number
   {
      return this._process;
   }
   
   /**
    * v4 气条改成四个独立胶囊段（48x12），每段内部 fill（45x9）按 0~1 缩放。
    * 旧实现是对 bar1..bar4 整段 scaleX，会把段框一起压扁；这里只动 fill。
    */
   public function setProcess(param1:Number) : void
   {
      this._process = param1;
      var _loc2_:int = 0;
      while(_loc2_ < 3)
      {
         var _loc3_:* = this._ui.bar["bar" + (_loc2_ + 1)];
         if(_loc3_)
         {
            var _loc4_:Number = param1 - _loc2_;
            if(_loc4_ < 0)
            {
               _loc4_ = 0;
            }
            else if(_loc4_ > 1)
            {
               _loc4_ = 1;
            }
            _loc3_.visible = true;
            if(_loc3_.fill)
            {
               _loc3_.fill.visible = _loc4_ > 0;
               _loc3_.fill.scaleX = _loc4_;
            }
         }
         _loc2_++;
      }
      if(this._ui.txtmc)
      {
         this._ui.txtmc.gotoAndStop(int(param1) + 1);
      }
   }
   
   public function setDirect(param1:int) : void
   {
      this._ui.txtmc.scaleX = param1 > 0 ? 1 : -1;
   }
}

class InsFzBar
{
   
   private var _ui:*;
   
   private var _process:Number = 0;
   
   private var _scroll:Rectangle;
   
   private var _height:Number;
   
   public function InsFzBar(param1:*)
   {
      super();
      this._ui = param1;
      this._scroll = null;
      this._height = 1;
      if(this._ui.barmc)
      {
         this._ui.barmc.scaleX = 0;
         this._ui.barmc.scaleY = 1;
      }
   }
   
   public function get ui() : DisplayObject
   {
      return this._ui;
   }
   
   public function getProcess() : Number
   {
      return this._process;
   }
   
   public function setProcess(param1:Number) : void
   {
      this._process = param1;
      if(this._ui.barmc)
      {
         this._ui.barmc.scaleX = param1;
      }
   }
}
