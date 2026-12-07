package net.play5d.game.bvn.ui.fight
{
   import flash.display.*;
   import flash.events.Event;
   import flash.geom.*;
   import net.play5d.game.bvn.data.GameMode;
   import net.play5d.game.bvn.data.GameRunFighterGroup;
   import net.play5d.game.bvn.fighter.FighterMain;
   import net.play5d.game.bvn.ui.*;
   
   public class FightBar
   {
      
      private var _ui:*;
      
      private var _faceGroup1:FightFaceGroup;
      
      private var _faceGroup2:FightFaceGroup;
      
      private var _hpBar1:FighterHpBar;
      
      private var _hpBar2:FighterHpBar;
      
      /** 多人模式（2v2 / 1v2）第二角色的血量条：bar3 = 1P 队第二人，bar4 = 2P 队第二人 */
      private var _hpBar3:FighterHpBar;
      
      private var _hpBar4:FighterHpBar;
      
      private var _extraFighter3:FighterMain;
      
      private var _extraFighter4:FighterMain;
      
      private var _showExtra3:Boolean;
      
      private var _showExtra4:Boolean;
      
      private var _energyBar1:EnergyBar;
      
      private var _energyBar2:EnergyBar;
      
      private var _score:FightScoreUI;
      
      private var _isFadIn:Boolean;
      
      private var _timerMc:FightTimeUI;
      
      private var _winUI1:WinUI;
      
      private var _winUI2:WinUI;
      
      private var _isRenderAnimate:Boolean = false;
      
      private var _bp:Bitmap;
      
      private var _parent:DisplayObjectContainer;
      
      private var _children:Vector.<DisplayObject>;
      
      private var _drawMatrix:Matrix;
      
      private var _empytBd:BitmapData;
      
      /** BITMAP_UI：gotoAndStop 后的同一帧 draw 可能还是上一帧的补间中间态，延迟一帧重烘。 */
      private var _needRebake:Boolean = false;
      
      /** 首次/换帧后至少再烘两次：第一次 draw 可能仍是跳帧前的补间中间态。 */
      private var _bakeDelay:int = 0;
      
      public function FightBar(param1:*)
      {
         super();
         this._ui = param1;
         this._faceGroup1 = new FightFaceGroup(this._ui.face1);
         this._faceGroup2 = new FightFaceGroup(this._ui.face2);
         this._faceGroup2.setDirect(-1);
         this._hpBar1 = new FighterHpBar(this._ui.bar1);
         this._hpBar2 = new FighterHpBar(this._ui.bar2);
         this._energyBar1 = new EnergyBar(this._ui.energy1);
         this._energyBar2 = new EnergyBar(this._ui.energy2);
         this._energyBar2.setDirect(-1);
         this._winUI1 = new WinUI(this._ui.win_p1,1);
         this._winUI2 = new WinUI(this._ui.win_p2,2);
         this._timerMc = new FightTimeUI(this._ui.timemc);
         if(GameUI.BITMAP_UI)
         {
            this.initBitmapUI();
         }
         else
         {
            this._ui.scoremc.visible = false;
         }
         this._ui.addEventListener("complete",this.uiPlayComplete);
      }
      
      public function get ui() : DisplayObject
      {
         return this._ui;
      }
      
      private function initBitmapUI() : void
      {
         this._ui.gotoAndStop("fadin_fin");
         this.initExtraHpBars();
         this.rebindMainBars();
         this._parent = this._ui.parent;
         try
         {
            this._parent.removeChild(this._ui);
         }
         catch(e:Error)
         {
         }
         var _loc1_:Rectangle = this._ui.getBounds(this._ui);
         this._drawMatrix = new Matrix(1,0,0,1,-_loc1_.x,-_loc1_.y);
         this._children = new Vector.<DisplayObject>();
         this._bp = new Bitmap();
         this._bp.bitmapData = new BitmapData(this._ui.width,this._ui.height,true,0);
         this._bp.x = _loc1_.x;
         this._bp.y = _loc1_.y;
         this._empytBd = new BitmapData(this._ui.width,this._ui.height,true,0);
         this.addChildren(this._hpBar1.ui);
         this.addChildren(this._hpBar2.ui);
         if(Boolean(this._hpBar3))
         {
            this.addChildren(this._hpBar3.ui);
         }
         if(Boolean(this._hpBar4))
         {
            this.addChildren(this._hpBar4.ui);
         }
         this.addChildren(this._energyBar1.ui);
         this.addChildren(this._energyBar2.ui);
         this.addChildren(this._bp);
         this.addChildren(this._winUI1.ui);
         this.addChildren(this._winUI2.ui);
         this.addChildren(this._ui.scoremc);
         // 计时文本必须最后加：静态位图 _bp 里有六边形，文本晚于它才能盖在上面。
         if(Boolean(this._timerMc.timeUI))
         {
            this.addChildren(this._timerMc.timeUI);
         }
         this.updateBitmap();
         this.setChildrenVisible(false);
         this._bakeDelay = 2;
      }
      
      private function setChildrenPosition(param1:DisplayObject) : void
      {
         var _loc2_:DisplayObjectContainer = param1.parent;
         while(Boolean(_loc2_) && _loc2_ != this._ui)
         {
            param1.x += _loc2_.x;
            param1.y += _loc2_.y;
            _loc2_ = _loc2_.parent;
         }
         param1.x += this._ui.x;
         param1.y += this._ui.y;
      }
      
      private function addChildren(param1:DisplayObject, param2:int = -1) : void
      {
         this.setChildrenPosition(param1);
         if(param2 == -1)
         {
            this._parent.addChild(param1);
         }
         else
         {
            this._parent.addChildAt(param1,param2);
         }
         this._children.push(param1);
      }
      
      private function setChildrenVisible(param1:Boolean) : void
      {
         var _loc2_:* = undefined;
         for each(_loc2_ in this._children)
         {
            if(Boolean(this._hpBar3) && _loc2_ == this._hpBar3.ui)
            {
               _loc2_.visible = param1 && this._showExtra3;
            }
            else if(Boolean(this._hpBar4) && _loc2_ == this._hpBar4.ui)
            {
               _loc2_.visible = param1 && this._showExtra4;
            }
            else
            {
               _loc2_.visible = param1;
            }
         }
      }
      
      public function destory() : void
      {
         var _loc1_:* = undefined;
         if(Boolean(this._ui))
         {
            this._ui.removeEventListener("complete",this.uiPlayComplete);
            this._ui.gotoAndStop("destory");
            this._ui = null;
         }
         if(Boolean(this._hpBar1))
         {
            this._hpBar1.destory();
            this._hpBar1 = null;
         }
         if(Boolean(this._hpBar2))
         {
            this._hpBar2.destory();
            this._hpBar2 = null;
         }
         if(Boolean(this._hpBar3))
         {
            this._hpBar3.destory();
            this._hpBar3 = null;
         }
         if(Boolean(this._hpBar4))
         {
            this._hpBar4.destory();
            this._hpBar4 = null;
         }
         this._extraFighter3 = null;
         this._extraFighter4 = null;
         this._showExtra3 = false;
         this._showExtra4 = false;
         if(Boolean(this._energyBar1))
         {
            this._energyBar1.destory();
            this._energyBar1 = null;
         }
         if(Boolean(this._energyBar2))
         {
            this._energyBar2.destory();
            this._energyBar2 = null;
         }
         if(GameUI.BITMAP_UI)
         {
            if(Boolean(this._bp))
            {
               this._bp.bitmapData.dispose();
               this._bp = null;
            }
            if(Boolean(this._empytBd))
            {
               this._empytBd.dispose();
               this._empytBd = null;
            }
            this._drawMatrix = null;
            for each(_loc1_ in this._children)
            {
               try
               {
                  this._parent.removeChild(_loc1_);
               }
               catch(e:Error)
               {
               }
            }
            this._children = null;
         }
      }
      
      private function uiPlayComplete(param1:Event) : void
      {
         if(this._isFadIn)
         {
            this._ui.visible = true;
         }
         else
         {
            this._ui.visible = false;
         }
      }
      
      public function initScore() : void
      {
         if(!GameUI.BITMAP_UI)
         {
            this._ui.scoremc.visible = true;
         }
         this._score = new FightScoreUI(this._ui.scoremc);
      }
      
      public function setScore(param1:int) : void
      {
         if(Boolean(this._score))
         {
            this._score.setScore(param1);
         }
      }
      
      public function showWin(param1:FighterMain, param2:int) : void
      {
         var _loc3_:WinUI = null;
         if(!param1)
         {
            return;
         }
         if(param2 < 0 || param2 > 2)
         {
            return;
         }
         switch(param1.team.id - 1)
         {
            case 0:
               _loc3_ = this._winUI1;
               break;
            case 1:
               _loc3_ = this._winUI2;
         }
         if(!_loc3_)
         {
            return;
         }
         _loc3_.show(param1.data,param2);
      }
      
      public function setFighter(param1:GameRunFighterGroup = null, param2:GameRunFighterGroup = null) : void
      {
         if(Boolean(param1))
         {
            this._faceGroup1.setFighter(param1);
            var _f1:FighterMain = param1.currentFighter ? param1.currentFighter : param1.fighter1;
            if(Boolean(_f1))
            {
               this._hpBar1.setFighter(_f1);
               this._energyBar1.setFighter(_f1);
            }
            // 2v2：1P 队的第二人（全场第 3 号角色）走 bar3；1v2 时 1P 没有第二人，bar3 隐藏。
            this._extraFighter3 = GameMode.isDuoMode() ? param1.fighter2 : null;
         }
         if(Boolean(param2))
         {
            this._faceGroup2.setFighter(param2);
            var _f2:FighterMain = param2.currentFighter ? param2.currentFighter : param2.fighter1;
            if(Boolean(_f2))
            {
               this._hpBar2.setFighter(_f2);
               this._energyBar2.setFighter(_f2);
            }
            // 2v2 / 1v2：2P 队的第二人（2v2 为第 4 号角色）走 bar4。
            this._extraFighter4 = (GameMode.isDuoMode() || GameMode.is1v2Mode()) ? param2.fighter2 : null;
         }
         this._showExtra3 = Boolean(this._extraFighter3);
         this._showExtra4 = Boolean(this._extraFighter4);
         if(Boolean(this._hpBar3) && Boolean(this._extraFighter3))
         {
            this._hpBar3.setFighter(this._extraFighter3);
         }
         if(Boolean(this._hpBar4) && Boolean(this._extraFighter4))
         {
            this._hpBar4.setFighter(this._extraFighter4);
         }
         this.updateExtraHpBarVisible();
         if(GameUI.BITMAP_UI)
         {
            this.updateBitmap();
         }
      }
      
      /**
       * hpbarmc 换帧后 bar1/bar2 是新实例；把主血条重绑到当前实例，
       * 否则血量数字与 scaleX 缩放都打在已脱离舞台的旧实例上，P2 会表现为反字/数字不动。
       */
      private function rebindMainBars() : void
      {
         if(!this._ui)
         {
            return;
         }
         if(this._hpBar1 && this._ui.bar1)
         {
            this._hpBar1.rebindUI(this._ui.bar1);
         }
         if(this._hpBar2 && this._ui.bar2)
         {
            this._hpBar2.rebindUI(this._ui.bar2);
         }
         // timemc 同帧也会换实例；不重绑的话计时文本会挂在旧实例上，六边形里没数字。
         if(this._timerMc && this._ui.timemc)
         {
            this._timerMc.rebindUI(this._ui.timemc);
         }
      }

      /**
       * 延迟两帧做一次兜底重绑/重烘。bar2 已在 XFL 里改为全时间线同符号，
       * 正常不会再换实例；这里只处理淡入/换人过程中偶发的旧引用。
       */
      private function refreshBarsAfterFrame() : void
      {
         if(!GameUI.BITMAP_UI || !this._ui || !this._parent || !this._children)
         {
            return;
         }
         this.initExtraHpBars();
         this.syncExtractedBar(this._hpBar1,this._ui.bar1);
         this.syncExtractedBar(this._hpBar2,this._ui.bar2);
         if(Boolean(this._hpBar3))
         {
            this.syncExtractedBar(this._hpBar3,this._ui.bar3);
         }
         if(Boolean(this._hpBar4))
         {
            this.syncExtractedBar(this._hpBar4,this._ui.bar4);
         }
         // 换完实例后再让 timer 跟到当前帧；HP wrapper 已是新实例，rebindUI 会早退。
         this.rebindMainBars();
         this.setChildrenVisible(this._isFadIn);
      }

      private function syncExtractedBar(param1:*, param2:*) : void
      {
         if(!param1 || !param2)
         {
            return;
         }
         if(param1.ui == param2 && Boolean(this._children) && this._children.indexOf(param2) >= 0)
         {
            return;
         }
         var old:DisplayObject = param1.ui;
         // 先在原父级（hpbarmc）内算好世界坐标——新实例这时可能还挂在时间线上。
         // 先摘父级再 setChildrenPosition 会漏掉 bar 自身的 tx/ty，thin bar 会落到 hpbarmc 原点。
         this.setChildrenPosition(param2);
         if(Boolean(old) && Boolean(old.parent) && old != param2)
         {
            try
            {
               old.parent.removeChild(old);
            }
            catch(e:Error)
            {
            }
         }
         if(Boolean(param2.parent))
         {
            try
            {
               param2.parent.removeChild(param2);
            }
            catch(e2:Error)
            {
            }
         }
         if(Boolean(this._children))
         {
            var idx:int = this._children.indexOf(old);
            if(idx >= 0)
            {
               this._children.splice(idx,1);
            }
         }
         param1.rebindUI(param2);
         var at:int = Boolean(this._bp) && this._bp.parent == this._parent ? int(this._parent.getChildIndex(this._bp)) : -1;
         if(at >= 0)
         {
            this._parent.addChildAt(param2,at);
         }
         else
         {
            this._parent.addChild(param2);
         }
         if(Boolean(this._children))
         {
            this._children.push(param2);
         }
      }

      /**
       * 2v2/1v2：多一根 251x18 的 thin bar，辅助单元和耐力条整体下移，
       * 避免气条/徽章压住 thin bar 或耐力条。BITMAP_UI 下 energy ui 已是世界坐标。
       */
      public function setLayoutMode(param1:Boolean) : void
      {
         var _loc2_:Number = param1 ? 98 : 76;
         if(!GameUI.BITMAP_UI)
         {
            _loc2_ = param1 ? 89 : 33.5;
         }
         if(Boolean(this._energyBar1) && Boolean(this._energyBar1.ui))
         {
            this._energyBar1.ui.y = _loc2_;
         }
         if(Boolean(this._energyBar2) && Boolean(this._energyBar2.ui))
         {
            this._energyBar2.ui.y = _loc2_;
         }
         if(GameUI.BITMAP_UI && Boolean(this._bp) && Boolean(this._ui))
         {
            this._needRebake = true;
            this._bakeDelay = 2;
         }
      }

      /**
       * hpbar_mc 里的 bar3 / bar4 只在 fadin_fin 帧存在（非位图模式要等动画播到该帧）。
       * 负责建包装器、绑角色、校正可见性；非位图模式每次淡入都调用一次以取新帧实例。
       */
      private function initExtraHpBars() : void
      {
         if(!this._ui)
         {
            return;
         }
         var _loc1_:DisplayObject = this._ui.bar3;
         var _loc2_:DisplayObject = this._ui.bar4;
         if(!_loc1_ || !_loc2_)
         {
            return;
         }
         // XFL（旧发布版）里 bar3 是 a=-1，会把 P1 第二根细血条翻到屏幕左侧外面，
         // 只剩右端一截露在 x=120 附近。z_hpbar_thin 是左端帽的 P1 版式，必须正放。
         this.normalizeThinBar(_loc1_);
         if(!this._hpBar3 || this._hpBar3.ui != _loc1_)
         {
            this._hpBar3 = new FighterHpBar(_loc1_);
         }
         if(!this._hpBar4 || this._hpBar4.ui != _loc2_)
         {
            this._hpBar4 = new FighterHpBar(_loc2_);
         }
         if(Boolean(this._extraFighter3))
         {
            this._hpBar3.setFighter(this._extraFighter3);
         }
         if(Boolean(this._extraFighter4))
         {
            this._hpBar4.setFighter(this._extraFighter4);
         }
         this.updateExtraHpBarVisible();
      }
      
      private function normalizeThinBar(param1:DisplayObject) : void
      {
         if(!param1)
         {
            return;
         }
         var m:Matrix = param1.transform.matrix;
         if(m.a < 0)
         {
            m.a = 1;
            m.b = 0;
            m.c = 0;
            param1.transform.matrix = m;
         }
      }
      
      private function updateExtraHpBarVisible() : void
      {
         if(Boolean(this._hpBar3))
         {
            this._hpBar3.ui.visible = this._isFadIn && this._showExtra3;
         }
         if(Boolean(this._hpBar4))
         {
            this._hpBar4.ui.visible = this._isFadIn && this._showExtra4;
         }
      }
      
      private function updateBitmap() : void
      {
         this._bp.bitmapData.copyPixels(this._empytBd,new Rectangle(0,0,this._empytBd.width,this._empytBd.height),new Point());
         this._bp.bitmapData.draw(this._ui,this._drawMatrix);
      }
      
      public function render() : void
      {
         if(this._bakeDelay > 0)
         {
            --this._bakeDelay;
            if(this._bakeDelay <= 0)
            {
               this.refreshBarsAfterFrame();
            }
            if(Boolean(this._bp) && Boolean(this._ui))
            {
               this.updateBitmap();
            }
         }
         else if(this._needRebake)
         {
            this._needRebake = false;
            this.updateBitmap();
         }
         this._hpBar1.render();
         this._hpBar2.render();
         if(this._showExtra3 && Boolean(this._hpBar3) && Boolean(this._extraFighter3))
         {
            this._hpBar3.render();
         }
         if(this._showExtra4 && Boolean(this._hpBar4) && Boolean(this._extraFighter4))
         {
            this._hpBar4.render();
         }
         this._energyBar1.render();
         this._energyBar2.render();
         this._timerMc.render();
      }
      
      public function fadIn(param1:Boolean) : void
      {
         if(this._isFadIn)
         {
            return;
         }
         this._isFadIn = true;
         if(GameUI.BITMAP_UI)
         {
            this.setChildrenVisible(true);
            this._needRebake = true;
            this._bakeDelay = 2;
            return;
         }
         this._ui.visible = true;
         if(param1)
         {
            this._ui.gotoAndStop("fadin");
            this._isRenderAnimate = true;
         }
         else
         {
            this._ui.gotoAndStop("fadin_fin");
            this.initExtraHpBars();
            this.rebindMainBars();
         }
      }
      
      public function fadOut(param1:Boolean) : void
      {
         if(!this._isFadIn)
         {
            return;
         }
         this._isFadIn = false;
         if(GameUI.BITMAP_UI)
         {
            this.setChildrenVisible(false);
            return;
         }
         if(param1)
         {
            this._ui.gotoAndStop("fadout");
            this._isRenderAnimate = true;
         }
         else
         {
            this._ui.visible = false;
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
            if(_loc1_ == "fadin_fin")
            {
               // 非位图模式：动画走到 fadin_fin 时 bar3/bar4 才出现在时间线上
               this.initExtraHpBars();
               this.rebindMainBars();
            }
            return;
         }
         this._ui.nextFrame();
      }
   }
}

