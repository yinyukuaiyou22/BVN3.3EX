package net.play5d.game.bvn.ui.fight
{
   import flash.display.DisplayObject;
   import flash.text.TextField;
   import net.play5d.game.bvn.utils.*;

   /**
    * 分数：B1 起 txtmc_score 已从位图数字改成单帧文本。
    * score_mc 在 BITMAP_UI 模式下会被 FightBar 移出静态快照，这里只把文本挂进 ct。
    */
   public class FightScoreUI
   {
      private var _ui:*;

      private var _holder:DisplayObject;

      private var _txt:TextField;

      public function FightScoreUI(param1:*)
      {
         super();
         this._ui = param1;
         var _loc2_:Class = ResUtils.I.getItemClass(ResUtils.I.fight,"txtmc_score");
         if(_loc2_)
         {
            this._holder = new _loc2_();
            this._txt = this._holder.txt;
            this._ui.ct.addChild(this._holder);
         }
      }

      public function setScore(param1:int) : void
      {
         if(this._txt)
         {
            this._txt.text = String(param1);
         }
      }
   }
}
