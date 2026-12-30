package net.play5d.game.bvn.state
{
   import flash.display.*;
   import flash.text.*;
   import flash.utils.*;
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.ctrl.*;
   import net.play5d.game.bvn.data.*;
   import net.play5d.game.bvn.input.*;
   import net.play5d.game.bvn.interfaces.*;
   import net.play5d.game.bvn.ui.*;
   import net.play5d.game.bvn.utils.*;
   import net.play5d.kyo.stage.*;
   
   public class MenuState extends Sprite implements Istage
   {
      
      private var _ui:*;
      
      private var _btnGroup:MenuBtnGroup;
      
      private var _versionTxt:TextField;
      
      public function MenuState()
      {
         super();
      }
      
      public function get display() : DisplayObject
      {
         return this._ui;
      }
      
      public function build() : void
      {
         Debugger.log("[MenuState]","build() enter");
         this._ui = ResUtils.I.createDisplayObject(ResUtils.I.title,ResUtils.TITLE);
         this._ui.gotoAndStop(1);
         GameInterface.instance.initTitleUI(this._ui);
         GameInputer.enabled = false;
         // 2026-12-21：重进主菜单先清一次输入状态（各输入源按下表 + justDown 锁存）。
         // 从选人/对局用键盘返回时可能残留旧的按下态/边沿，会导致下面的 anyKey(1) 不出边沿、
         // 标题画面停在「按任意键」不显示菜单按钮。清空后需等 500ms 恢复总闸再按键。
         GameInputer.clearInput();
         SoundCtrl.I.BGM(AssetManager.I.getSound("op"));
         Debugger.log("[MenuState]","build() done, ui=",this._ui != null ? "ok" : "NULL");
      }
      
      public function afterBuild() : void
      {
         // 2026-11-19：先挂「恢复输入」的定时器，再做可能抛异常的初始化。
         // build() 里把 GameInputer.enabled 关了，恢复动作原本排在 gotoAndPlay 之后；
         // 一旦 gotoAndPlay 抛异常，定时器根本挂不上，表现为「回到主菜单后键盘/手柄全部无响应、且没有任何日志」。
         setTimeout(function():void
         {
            try
            {
               _ui.buttonMode = true;
               _ui.useHandCursor = true;
               if(GameConfig.TOUCH_MODE)
               {
                  _ui.addEventListener("touchTap",showBtns);
               }
               else
               {
                  _ui.addEventListener("click",showBtns);
               }
               GameRender.add(render);
               GameInputer.focus();
            }
            catch(e:Error)
            {
               Debugger.log("[MenuState] afterBuild init FAILED:",e.message);
            }
            // 兜底：build() 里把总闸关了，这里无论初始化是否异常都必须恢复，
            // 否则一旦上面抛异常，GameInputer.enabled 会永久停在 false（表现为键盘/触屏全部失效、卡在菜单）
            GameInputer.enabled = true;
         },500);
         Debugger.log("[MenuState]","afterBuild input-restore timer armed");
         this._ui.gotoAndPlay(2);
         this._versionTxt = new TextField();
         UIUtils.formatText(this._versionTxt,{
            "color":0,
            "size":18
         });
         // 2026-12-04：V2.0.5 转正式版，角标去掉「测试版」后缀；版本号仍只在 MainGame.VERSION 改一处。
         this._versionTxt.text = MainGame.VERSION;
         this._versionTxt.autoSize = "left";
         this._versionTxt.x = GameConfig.GAME_SIZE.x - this._versionTxt.width - 15;
         this._versionTxt.y = GameConfig.GAME_SIZE.y - this._versionTxt.height - 10;
         this._ui.addChild(this._versionTxt);
         if(Boolean(GameData.I.isFristRun) && Boolean(MainGame.UPDATE_INFO))
         {
            GameData.I.isFristRun = false;
            GameUI.alert("UPDATE",MainGame.UPDATE_INFO);
         }
      }
      
      private function render() : void
      {
         if(GameInputer.anyKey(1))
         {
            this.showBtns();
         }
      }
      
      private function showBtns(... rest) : void
      {
         Debugger.log("[MenuState]","showBtns()");
         var ct:Sprite = null;
         var params:Array = rest;
         this._ui.removeEventListener("click",this.showBtns);
         this._ui.removeEventListener("touchTap",this.showBtns);
         GameRender.remove(this.render);
         this._ui.buttonMode = false;
         this._ui.useHandCursor = false;
         this._ui.gotoAndPlay("menu");
         SoundCtrl.I.playSwcSound(snd_menu5);
         this._btnGroup = new MenuBtnGroup();
         this._btnGroup.enabled = false;
         // 2026-10-27 排版重做：菜单改成左侧竖列，锚点必须能静态推导 ⇒ 直接挂 _ui 顶层、原点归零，
         // 位置全部由 MenuBtnGroup.layoutColumns() 在自己的局部坐标系里决定（MARGIN_LEFT/MARGIN_TOP）。
         // 原来挂 title.swf 的 btnct 并把组设在 (470,100)：btnct 的位移/缩放未知且可能被 title 动画驱动，
         // 挂进去会让「左边距 24」退化成 (24 - ct.x)/ct.scaleX 这种运行时补偿，动画一介入还会漂移。
         ct = this._ui.getChildByName("btnct") as Sprite;
         this._btnGroup.x = 0;
         this._btnGroup.y = 0;
         this._ui.addChild(this._btnGroup);
         Debugger.log("[MENU] btnct=" + (Boolean(ct) ? "found(ignored)" : "none") + " anchor=(0,0)+layoutMargin");
         this._btnGroup.build();
         this._btnGroup.fadIn(0.2,0.04);
         setTimeout(function():void
         {
            _btnGroup.enabled = true;
         },400);
      }
      
      public function destory(param1:Function = null) : void
      {
         Debugger.log("[MenuState]","destory()");
         if(Boolean(this._btnGroup))
         {
            try
            {
               this._btnGroup.parent.removeChild(this._btnGroup);
            }
            catch(e:Error)
            {
            }
            this._btnGroup.destory();
            this._btnGroup = null;
         }
         GameInputer.enabled = false;
      }
   }
}

