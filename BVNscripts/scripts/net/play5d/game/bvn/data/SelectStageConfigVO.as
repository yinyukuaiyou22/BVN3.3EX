package net.play5d.game.bvn.data
{
   import flash.geom.*;
   
   public class SelectStageConfigVO
   {
      
      public var x:Number = 0;
      
      public var y:Number = 0;
      
      public var width:Number = 800;
      
      public var height:Number = 600;
      
      public var top:Number = 0;
      
      public var bottom:Number = 0;
      
      public var left:Number = 0;
      
      public var right:Number = 0;
      
      public var charList:SelectCharListConfigVO;
      
      public var assistList:SelectCharListConfigVO;
      
      // 旧配置仍保留原始几何数据，书本视图另行投影。
      public var unitSize:Point = new Point(60,60);
      
      public function SelectStageConfigVO()
      {
         super();
      }
      
      public function setByXML(param1:XML) : void
      {
         // 两份名单都通过校验后再切换，避免外置配置只生效一半。
         var fighters:SelectCharListConfigVO = readBookList(param1.char_list);
         var assists:SelectCharListConfigVO = readBookList(param1.assist_list);
         var _loc2_:Object = param1.stage_setting.layout;
         this.x = Number(_loc2_.@x);
         this.y = Number(_loc2_.@y);
         this.width = Number(_loc2_.@width);
         this.height = Number(_loc2_.@height);
         this.top = Number(_loc2_.@top);
         this.bottom = Number(_loc2_.@bottom);
         this.left = Number(_loc2_.@left);
         this.right = Number(_loc2_.@right);
         this.charList = fighters;
         this.assistList = assists;
      }
      
      // 手写页面只声明有内容的格子。单侧可用 item 顺排，也可以用 row 指定换行。
      private function readBookList(nodes:XMLList) : SelectCharListConfigVO
      {
         if(!nodes.page.length()) return newListByXML(nodes);
         if(nodes.row.length()) throw new ArgumentError("select.xml 同一名单不能混用 page 和 row");
         var result:SelectCharListConfigVO = new SelectCharListConfigVO();
         result.HCount = 8;
         for each(var page:XML in nodes.page)
         {
            readSide(result,page.left,0);
            readSide(result,page.right,4);
            result.pageCount++;
         }
         result.VCount = result.pageCount * 4;
         result.authoredItems = result.list.length;
         return result;
      }

      private function readSide(result:SelectCharListConfigVO, side:XMLList, column:int) : void
      {
         var rows:Boolean = side.row.length() > 0;
         var index:int = 0;
         for each(var node:XML in side.children())
         {
            if(node.nodeKind() != "element") continue;
            var cells:XMLList = rows ? node.item : new XMLList(node);
            if((rows && node.localName() != "row") || (!rows && node.localName() != "item") ||
               cells.length() > 4 || index >= 16)
            {
               throw new ArgumentError("select.xml 第 " + (result.pageCount + 1) + " 屏每侧限 4 行 4 列，不能混用 row 和 item");
            }
            for each(var cell:XML in cells)
            {
               var item:SelectCharListItemVO = new SelectCharListItemVO(column + index % 4,
                  result.pageCount * 4 + int(index / 4),String(cell.text()).replace(/^\s+|\s+$/g,""));
               for each(var plugin:XML in cell.plugin)
               {
                  if(!item.pluginIDs) item.pluginIDs = [];
                  item.pluginIDs.push(String(plugin.@id));
               }
               result.list.push(item);
               index++;
            }
            if(rows) index += 4 - cells.length();
         }
      }

      private function newListByXML(param1:XMLList) : SelectCharListConfigVO
      {
         var _loc2_:int = 0;
         var _loc3_:XML = null;
         var _loc4_:Point = null;
         var _loc5_:String = null;
         var _loc6_:Array = null;
         var _loc7_:int = 0;
         var _loc8_:XML = null;
         var _loc9_:String = null;
         var _loc10_:Point = null;
         var _loc11_:String = null;
         var _loc12_:Array = null;
         var _loc13_:SelectCharListItemVO = null;
         var _loc14_:SelectCharListConfigVO = new SelectCharListConfigVO();
         _loc14_.VCount = param1.children().length();
         while(_loc2_ < param1.children().length())
         {
            _loc3_ = param1.children()[_loc2_];
            _loc4_ = null;
            _loc5_ = _loc3_.@offset;
            if(Boolean(_loc5_) && _loc5_.length > 0)
            {
               _loc6_ = _loc5_.split(",");
               _loc4_ = new Point(_loc6_[0],_loc6_[1]);
            }
            if(_loc14_.HCount < _loc3_.children().length())
            {
               _loc14_.HCount = _loc3_.children().length();
            }
            _loc7_ = 0;
            while(_loc7_ < _loc3_.children().length())
            {
               _loc8_ = _loc3_.children()[_loc7_];
               // === 批次 6.6 BUG FIX: 改用 .text() 而非 .toString() ===
               // 原因：toString() 会序列化整段 XML（含 <plugin> 子节点），导致 FighterModel 查不到
               // 修复：.text() 只取 <item> 文本节点，plugin 子节点在行 107-114 单独处理
               _loc9_ = _loc8_.text();
               // === 批次 6.6 BUG FIX 结束 ===
               if(Boolean(_loc9_) && _loc9_.length < 1)
               {
                  _loc9_ = null;
               }
               _loc10_ = _loc4_ ? _loc4_.clone() : null;
               _loc11_ = _loc8_.@offset;
               if(Boolean(_loc11_) && _loc11_.length > 0)
               {
                  _loc12_ = _loc11_.split(",");
                  if(Boolean(_loc10_))
                  {
                     _loc10_.x += Number(_loc12_[0]);
                     _loc10_.y += Number(_loc12_[1]);
                  }
                  else
                  {
                     _loc10_ = new Point(_loc12_[0],_loc12_[1]);
                  }
               }
               _loc13_ = new SelectCharListItemVO(_loc7_,_loc2_,_loc9_,_loc10_);
               // === 批次 6.1: 解析 item 下的 plugin 子节点列表 ===
               if(_loc8_.plugin.length() > 0)
               {
                  _loc13_.pluginIDs = [];
                  for each(var _loc15_:XML in _loc8_.plugin)
                  {
                     _loc13_.pluginIDs.push(String(_loc15_.@id));
                  }
               }
               // === 批次 6.1 结束 ===
               _loc14_.list.push(_loc13_);
               _loc7_++;
            }
            _loc2_++;
         }
         return _loc14_;
      }
   }
}

