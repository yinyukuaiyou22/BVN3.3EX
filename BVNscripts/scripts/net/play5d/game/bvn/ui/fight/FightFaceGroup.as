package net.play5d.game.bvn.ui.fight
{
   import flash.display.DisplayObject;
   import net.play5d.game.bvn.data.FighterVO;
   import net.play5d.game.bvn.data.GameMode;
   import net.play5d.game.bvn.data.GameRunFighterGroup;
   import net.play5d.game.bvn.fighter.FighterMain;
   
   public class FightFaceGroup
   {
      
      private var _ui:*;
      
      private var _face1:FightFaceUI;
      
      private var _face2:FightFaceUI;
      
      private var _face3:FightFaceUI;
      
      public function FightFaceGroup(param1:*)
      {
         super();
         this._ui = param1;
         this._ui.cacheAsBitmap = true;
         this._face1 = new FightFaceUI(this._ui.face);
         this._face2 = new FightFaceUI(this._ui.face2);
         this._face3 = new FightFaceUI(this._ui.face3);
      }
      
      public function get ui() : DisplayObject
      {
         return this._ui;
      }
      
      public function setFighter(param1:GameRunFighterGroup = null) : void
      {
         this._ui.cacheAsBitmap = false;
         if(Boolean(param1.currentFighter))
         {
            this._face1.setData(param1.currentFighter.data);
         }
         // 换人模式(TAG)：场上只有 1 人，第二格恒显示「后备角色」，第三格留空。
         // 原 switch 是按 currentFighter 是 fighter1/2/3 顺序推的，换到 fighter2 时会把后备藏掉。
         if(GameMode.isTagMode())
         {
            var _loc1_:FighterMain = param1.currentFighter == param1.fighter1 ? param1.fighter2 : param1.fighter1;
            this._face2.setData(Boolean(_loc1_) ? _loc1_.data : null);
            this._face3.setData(null);
            this._ui.cacheAsBitmap = true;
            return;
         }
         switch(param1.currentFighter)
         {
            case param1.fighter1:
               this._face2.setData(param1.fighter2 ? param1.fighter2.data : null);
               this._face3.setData(param1.fighter3 ? param1.fighter3.data : null);
               break;
            case param1.fighter2:
               this._face2.setData(param1.fighter3 ? param1.fighter3.data : null);
               this._face3.setData(null);
               break;
            case param1.fighter3:
               this._face2.setData(null);
               this._face3.setData(null);
         }
         this._ui.cacheAsBitmap = true;
      }
      
      public function setDirect(param1:int) : void
      {
         this._face1.setDirect(param1);
         this._face2.setDirect(param1);
         this._face3.setDirect(param1);
      }
   }
}

