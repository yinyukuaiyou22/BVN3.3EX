package net.play5d.game.bvn.ui.fight
{
   import flash.display.DisplayObject;
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.Debugger;
   import net.play5d.game.bvn.fighter.FighterMain;
   
   public class FighterHpBar
   {
      
      private var _ui:*;
      
      private var _bar:DisplayObject;
      
      private var _redbar:DisplayObject;
      
      private var _fighter:FighterMain;
      
      private var _hprate:Number = 1;
      
      private var _redBarMoving:Boolean;
      
      private var _redBarMoveDelay:int;
      
      private var _justHurtFly:Boolean;

      /** 当前血条是否镜像摆放（bar2/bar3/bar4 在 元件39 里是 a=-1） */
      private var _mirrored:Boolean;

      /** `hpLabel` 在符号内的原始 x：不同血条符号（P1 / P2 专用板）基准不同，不能写死 0/28 */
      private var _hpLabelBaseX:Number = NaN;

      public function FighterHpBar(param1:*)
      {
         super();
         this._ui = param1;
         this._bar = this._ui.bar;
         this._redbar = this._ui.redbar;
         this._hpLabelBaseX = this._ui.hpLabel ? Number(this._ui.hpLabel.x) : NaN;
         this.applyMirror();
      }

      /**
       * hpbarmc 播到 fadin_fin 时会重建 bar1/bar2 实例，构造期拿到的旧实例会脱离舞台。
       * 用它换到当前帧的实例，并重新做镜像帧判定（否则 P2 的数字会保持未镜像的样子＝反字）。
       */
      public function rebindUI(param1:*) : void
      {
         if(!param1 || param1 == this._ui)
         {
            return;
         }
         this._ui = param1;
         this._bar = param1.bar;
         this._redbar = param1.redbar;
         this._hpTextApplied = false;
         this._mirrored = false;
         this._hpLabelBaseX = param1.hpLabel ? Number(param1.hpLabel.x) : NaN;
         this.applyMirror();
      }

      /**
       * hp / hp2 的第 2 帧是反向版式，用来抵消血条实例自身的镜像。
       * 原先只有 元件33 的帧脚本对 bar2 做这件事，bar3/bar4（2v2 / 1v2 的第二根血条）
       * 拿不到，导致它们的血量数字是反的。这里改成按实例 scaleX 符号判断，与实例名无关。
       */
      private function applyMirror() : void
      {
         if(!this._ui)
         {
            return;
         }
         // 注意：XFL 里 a=-1 的实例读 scaleX 不一定是负数（Flash 可能分解成 rotation=180），
         // 这里直接看局部矩阵的 a 分量，保证 bar2/bar3/bar4 的镜像帧判定稳定。
         var mirrored:Boolean = this._ui.transform.matrix.a < 0;
         if(mirrored == this._mirrored && this._hpTextApplied)
         {
            return;
         }
         this._mirrored = mirrored;
         this._hpTextApplied = true;
         var frame:int = mirrored ? 2 : 1;
         if(this._ui.hp)
         {
            this._ui.hp.gotoAndStop(frame);
            // 双保险：即使 timeline 第 2 帧没生效，也把数字容器原地反翻（宽 44）。
            var _loc6_:* = this._ui.hp.mc;
            if(_loc6_)
            {
               _loc6_.scaleX = mirrored ? -1 : 1;
               _loc6_.x = mirrored ? 44 : 0;
            }
         }
         if(this._ui.hp2)
         {
            this._ui.hp2.gotoAndStop(frame);
            var _loc7_:* = this._ui.hp2.mc2;
            if(_loc7_)
            {
               _loc7_.scaleX = mirrored ? -1 : 1;
            }
         }
         // 端帽里的「HP」文字：镜像实例要把文字本身再翻一次（宽 28），否则 P2 读成反字。
         // 位置按该符号自己的原始 x 补回，不写死 0/28（z_hpbar_p2 的标签在 223，不镜像）。
         var _loc8_:* = this._ui.hpLabel;
         if(_loc8_)
         {
            if(isNaN(this._hpLabelBaseX))
            {
               this._hpLabelBaseX = Number(_loc8_.x);
            }
            _loc8_.scaleX = mirrored ? -1 : 1;
            _loc8_.x = mirrored ? Number(this._hpLabelBaseX) + 28 : Number(this._hpLabelBaseX);
            _loc8_.y = 4;
         }
      }

      private var _hpTextApplied:Boolean = false;

      
      public function get ui() : DisplayObject
      {
         return this._ui;
      }
      
      public function destory() : void
      {
         this._fighter = null;
      }
      
      public function setFighter(param1:FighterMain) : void
      {
         this._fighter = param1;
         this.applyMirror();
      }

      public function render() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         if(!this._fighter || !this._bar || !this._redbar)
         {
            return;
         }
         this.applyMirror();
         var _loc3_:Number = this._fighter.hp / this._fighter.hpMax;
         if(Boolean(this._redBarMoving) && _loc3_ != this._hprate)
         {
            this._redbar.scaleX = this._hprate;
            this._redBarMoving = false;
         }
         this._hprate = _loc3_;
         var _loc4_:Number = this._hprate - this._bar.scaleX;
         var _loc5_:Number = _loc4_ < 0 ? 0.4 : 0.04;
         if(Math.abs(_loc4_) < 0.01)
         {
            this._bar.scaleX = this._hprate;
         }
         else
         {
            this._bar.scaleX += _loc4_ * _loc5_;
         }
         switch(this._fighter.actionState - 21)
         {
            case 0:
               this._redBarMoveDelay = 100;
               break;
            case 1:
            case 2:
               if(this._redBarMoveDelay > 0)
               {
                  if(!this._justHurtFly)
                  {
                     this._redBarMoveDelay = 1.5 * GameConfig.FPS_GAME;
                     this._justHurtFly = true;
                  }
                  else if(this._redBarMoveDelay > 0)
                  {
                     --this._redBarMoveDelay;
                  }
               }
               break;
            default:
               this._redBarMoveDelay = 0;
               this._justHurtFly = false;
         }
         if(this._redBarMoveDelay <= 0)
         {
            _loc1_ = this._hprate - this._redbar.scaleX;
            _loc2_ = _loc1_ < 0 ? 0.1 : 0.02;
            if(Math.abs(_loc1_) < 0.01)
            {
               this._redbar.scaleX = this._hprate;
               this._redBarMoving = false;
            }
            else
            {
               this._redbar.scaleX += _loc1_ * _loc2_;
               this._redBarMoving = true;
            }
         }
         this.updateHpText();
      }
      
      /**
       * 血条上的数字与伤害飘字。
       * 原先 bar1/bar2 由 元件33 的帧脚本刷新、bar3/bar4 由本方法兜底，两套并存；
       * 现在四条血条统一由这里驱动（帧脚本已删除），伤害飘字 hptxt2 也一并补上。
       */
      private function updateHpText() : void
      {
         if(!this._fighter)
         {
            return;
         }
         var _loc1_:* = this._ui ? this._ui.hp : null;
         if(_loc1_ && _loc1_.mc && _loc1_.mc.hptxt)
         {
            _loc1_.mc.hptxt.text = Math.round(this._fighter.hp).toString();
         }
         var _loc2_:* = this._ui ? this._ui.hp2 : null;
         if(_loc2_ && _loc2_.mc2 && _loc2_.mc2.hptxt2)
         {
            var _loc3_:int = int(this._fighter.currentHurtDamage());
            _loc2_.mc2.hptxt2.text = _loc3_ > 0 ? "-" + Math.round(_loc3_).toString() : "";
         }
      }
   }
}

