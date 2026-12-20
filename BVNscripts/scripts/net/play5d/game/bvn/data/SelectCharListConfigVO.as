package net.play5d.game.bvn.data
{
   public class SelectCharListConfigVO
   {
      // 仅显式 page 占用整屏，加载器后补的角色从下一屏开始。
      public var pageCount:int;
      public var authoredItems:int;

      public function bookLayout() : SelectCharListConfigVO
      {
         var view:SelectCharListConfigVO = new SelectCharListConfigVO();
         view.HCount = 8;
         view.VCount = pageCount * 4;
         var slot:int = pageCount * 32;
         for(var i:int = 0; i < list.length; ++i)
         {
            var source:SelectCharListItemVO = list[i];
            if(!source || !source.fighterID) continue;
            var col:int = source.x;
            var row:int = source.y;
            if(i >= authoredItems)
            {
               col = int(slot % 32 / 16) * 4 + slot % 4;
               row = int(slot / 32) * 4 + int(slot % 16 / 4);
               slot++;
            }
            var item:SelectCharListItemVO = new SelectCharListItemVO(col,row,source.fighterID);
            item.pluginIDs = source.pluginIDs;
            view.list.push(item);
            view.VCount = Math.max(view.VCount,row + 1);
         }
         return view;
      }

      public var list:Array = [];

      public var HCount:int;

      public var VCount:int;
      
      public function SelectCharListConfigVO()
      {
         super();
      }
   }
}

