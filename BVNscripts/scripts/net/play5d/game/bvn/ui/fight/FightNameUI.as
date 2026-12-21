package net.play5d.game.bvn.ui.fight
{
   import flash.text.TextField;
   import flash.text.TextFormat;
   import flash.text.TextLineMetrics;
   import net.play5d.game.bvn.data.GameMode;
   import net.play5d.game.bvn.data.GameRunFighterGroup;
   import net.play5d.game.bvn.fighter.FighterMain;
   import net.play5d.game.bvn.ui.UIUtils;

   /**
    * 战斗 HUD 角色名绑定，取代「显示名称」元件里的帧脚本。
    *
    * 版式（元件 64 的 nameMc 内）：
    *   txt1 / txt2 —— P1 / P2 当前角色，主名（白，16.5）
    *   txt3 / txt4 —— 左队 / 右队 第二人，小号（纸色暗部 #D8CFC5，11）
    * 中文名走 device 字体 + UIUtils.LOCK_FONT，超框时按比例缩 scaleX，不裁字。
    *
    * 注意：这里只负责「写哪个文本框」。文字背后的纸带/吊牌是 B3 的美术件。
    */
   public class FightNameUI
   {
      private var _ui:*;

      private var _fields:Vector.<TextField>;
      private var _baseX:Vector.<Number>;
      private var _baseW:Vector.<Number>;

      /** 左右两侧是否各有第二个名字（TAG 后备 / 2v2 / 1v2 / 3v3）。
       *  单人名字可以用满整张卡；一旦有第二个名字，主名让出一部分宽度，
       *  小号副名少占长度，避免主名被分隔线截断。 */
      private var _multi1:Boolean = false;
      private var _multi2:Boolean = false;

      public function FightNameUI(param1:*)
      {
         super();
         this._ui = param1;
         this._fields = new Vector.<TextField>();
         this._baseX = new Vector.<Number>();
         this._baseW = new Vector.<Number>();
         this.collect(param1 ? param1.txt1 : null);
         this.collect(param1 ? param1.txt2 : null);
         this.collect(param1 ? param1.txt3 : null);
         this.collect(param1 ? param1.txt4 : null);
         this.applyFormat();
      }

      private function collect(param1:TextField) : void
      {
         if(!param1)
         {
            return;
         }
         this._fields.push(param1);
         this._baseX.push(param1.x);
         this._baseW.push(param1.width);
      }

      /**
       * 一次性锁定字体：device 字体在 XFL 里写的是美术字体名，这里统一改成
       * UIUtils.LOCK_FONT（Android 上是 Droid Sans Fallback），否则手机上会掉字。
       */
      private function applyFormat() : void
      {
         var _loc1_:TextField = null;
         var _loc2_:TextFormat = null;
         var _loc3_:int = 0;
         var mainSize1:Number = this._multi1 ? 12 : 13;
         var mainSize2:Number = this._multi2 ? 12 : 13;
         while(_loc3_ < this._fields.length)
         {
            _loc1_ = this._fields[_loc3_];
            _loc2_ = _loc1_.getTextFormat();
            UIUtils.formatText(_loc1_,{
               "size":_loc3_ == 0 ? mainSize1 : (_loc3_ == 1 ? mainSize2 : 10.5),
               "color":1710618,
               "align":_loc3_ % 2 == 0 ? "left" : "right"
            });
            _loc3_++;
         }
      }

      /**
       * 名字框位置：
       *   单人   —— 主名用满整张卡（P1 132..358，P2 右对齐到 668）
       *   多人   —— 主名留到分隔线前（P1 136..244 / P2 557..669），
       *             副名（11px→10.5）只占 92/96，给主名让出呼吸空间
       */
      private function layoutFor(param1:int) : Array
      {
         switch(param1)
         {
            case 0:
               return this._multi1 ? [136,108] : [132,226];
            case 1:
               return this._multi2 ? [557,112] : [442,226];
            case 2:
               return [251,92];
            case 3:
               return [447,96];
         }
         return [this._baseX[param1],this._baseW[param1]];
      }

      /**
       * 主入口：1v1 / 1v2 / 2v2 / TAG / 3v3 都走这里。
       * param3 / param4 是 TAG 模式的后备角色（FighterVO），非 TAG 时传 null。
       */
      public function setGroups(param1:GameRunFighterGroup, param2:GameRunFighterGroup, param3:* = null, param4:* = null) : void
      {
         if(!this._ui)
         {
            return;
         }
         var _loc5_:FighterMain = this.currentOf(param1);
         var _loc6_:FighterMain = this.currentOf(param2);
         var _loc7_:* = this.secondOf(param1,param3);
         var _loc8_:* = this.secondOf(param2,param4);
         var n1:String = this.nameOf(_loc5_);
         var n2:String = this.nameOf(_loc6_);
         var n3:String = this.nameOf(_loc7_);
         var n4:String = this.nameOf(_loc8_);
         this._multi1 = n3.length > 0;
         this._multi2 = n4.length > 0;
         this.applyFormat();
         this.put(0,n1,false);
         this.put(1,n2,true);
         this.put(2,n3,false);
         this.put(3,n4,true);
      }

      private function currentOf(param1:GameRunFighterGroup) : FighterMain
      {
         if(!param1)
         {
            return null;
         }
         return param1.currentFighter ? param1.currentFighter : param1.fighter1;
      }

      /**
       * 第二人规则：
       *   TAG    —— 后备角色（由 refreshTagGroup 传入）
       *   2v2    —— fighter2
       *   1v2    —— 只有 2P 侧有 fighter2，1P 侧自动为 null
       *   3v3    —— 下一名待上场角色（fighter2 / fighter3）
       */
      private function secondOf(param1:GameRunFighterGroup, param2:*) : *
      {
         if(!param1)
         {
            return null;
         }
         if(GameMode.isTagMode())
         {
            return param2;
         }
         if(GameMode.isDuoMode() || GameMode.is1v2Mode())
         {
            return param1.fighter2;
         }
         if(GameMode.isTeamMode())
         {
            return param1.getNextFighter() ? param1.getNextFighter() : (param1.fighter2 ? param1.fighter2 : param1.fighter3);
         }
         return null;
      }

      private function nameOf(param1:*) : String
      {
         if(!param1)
         {
            return "";
         }
         var _loc2_:* = param1.data ? param1.data : param1;
         if(Boolean(_loc2_) && Boolean(_loc2_.name))
         {
            return String(_loc2_.name);
         }
         return Boolean(param1.name) ? String(param1.name) : "";
      }

      private function put(param1:int, param2:String, param3:Boolean) : void
      {
         if(param1 >= this._fields.length)
         {
            return;
         }
         var _loc4_:TextField = this._fields[param1];
         var layout:Array = this.layoutFor(param1);
         var _loc5_:Number = Number(layout[0]);
         var _loc6_:Number = Number(layout[1]);
         _loc4_.scaleX = 1;
         _loc4_.x = _loc5_;
         _loc4_.text = param2;
         _loc4_.visible = param2.length > 0;
         if(!param2.length)
         {
            return;
         }
         var _loc7_:Number = _loc4_.textWidth;
         if(!_loc7_ || _loc7_ <= 0)
         {
            // 设备字体首次赋值时 textWidth 可能还是 0，用行度量兜底，否则不会缩、直接越框
            var _lm:TextLineMetrics = _loc4_.getLineMetrics(0);
            _loc7_ = _lm ? _lm.width : 0;
         }
         if(_loc7_ > _loc6_ - 4)
         {
            var _loc8_:Number = (_loc6_ - 4) / _loc7_;
            _loc4_.scaleX = _loc8_;
            if(param3)
            {
               _loc4_.x = _loc5_ + (_loc6_ - _loc6_ * _loc8_);
            }
         }
      }
   }
}
