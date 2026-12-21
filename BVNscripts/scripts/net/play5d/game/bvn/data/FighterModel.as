package net.play5d.game.bvn.data
{
   public class FighterModel
   {
      
      private static var _i:FighterModel;
      
      private var _fighterObj:Object;
      
      public function FighterModel()
      {
         super();
      }
      
      public static function get I() : FighterModel
      {
         if(!_i)
         {
            _i = new FighterModel();
         }
         return _i;
      }
      
      public function getAllFighters() : Object
      {
         return this._fighterObj;
      }
      
      public function getFighters(param1:int = -1, param2:Function = null) : Vector.<FighterVO>
      {
         var _loc4_:* = undefined;
         var _loc3_:Vector.<FighterVO> = new Vector.<FighterVO>();
         for each(_loc4_ in this._fighterObj)
         {
            if(param2 == null || Boolean(param2(_loc4_)))
            {
               if(param1 == -1 || _loc4_.comicType == param1)
               {
                  _loc3_.push(_loc4_);
               }
            }
         }
         return _loc3_;
      }
      
      public function getFighter(param1:String, param2:Boolean = false) : FighterVO
      {
         return this._fighterObj[param1];
      }
      
      // 预设始终可用。扩展编号只有在可选名单里出现时才占用书签。
      private var categories:Array;

      private function readCategories(xml:XML, reset:Boolean):void
      {
         if(reset || !categories)
         {
            categories = [{id:"all",label:"全部"}, {id:"0",label:"死神"},
                          {id:"1",label:"火影"}, {id:"other",label:"其他"}];
            for each(var preset:Object in categories)
               preset.icon = "assets/category/" + preset.id + ".png";
         }
         for each(var node:XML in xml.categories.category)
         {
            var id:String = String(node.@id);
            if(id != "all" && id != "other" && !/^(0|[1-9][0-9]*)$/.test(id)) continue;
            var entry:Object = null;
            for each(var existing:Object in categories)
               if(existing.id == id) { entry = existing; break; }
            if(!entry)
            {
               entry = {id:id,label:id,icon:""};
               categories.splice(categories.length - 1,0,entry);
            }
            if(String(node.@name).length) entry.label = String(node.@name);
            if(node.@icon.length()) entry.icon = String(node.@icon);
         }
      }

      public function bookCategories(source:SelectCharListConfigVO):Array
      {
         if(!categories) readCategories(<fighter_config/>,true);
         var groups:Object = {};
         var tabs:Array = [];
         for each(var entry:Object in categories)
         {
            var roster:SelectCharListConfigVO = entry.id == "all" ? source : new SelectCharListConfigVO();
            groups[entry.id] = roster;
            tabs.push({id:entry.id,label:entry.label,icon:entry.icon,roster:roster});
         }
         // 复用原始格子，bookLayout 会在副本上紧凑重排。通用随机只留在全部。
         for each(var item:SelectCharListItemVO in source.list)
         {
            if(!item || !item.fighterID) continue;
            var fighter:FighterVO = getFighter(item.fighterID);
            if(!fighter || fighter.comicType < 0 && fighter.id.indexOf("random") != -1) continue;
            var group:SelectCharListConfigVO = groups[String(fighter.comicType)] || groups.other;
            group.list.push(item);
         }
         return tabs.filter(function(tab:Object, index:int, array:Array):Boolean {
            return tab.id == "all" || tab.id == "other" || tab.id == "0" || tab.id == "1" || tab.roster.list.length > 0;
         });
      }

      public function initByXML(param1:XML) : void
      {
         var _loc3_:* = undefined;
         var _loc2_:FighterVO = null;
         this._fighterObj = {};
         readCategories(param1,true);
         for each(_loc3_ in param1.fighter)
         {
            _loc2_ = new FighterVO();
            _loc2_.initByXML(_loc3_);
            this._fighterObj[_loc2_.id] = _loc2_;
         }
      }

      /** Ensure backing store is initialized (safe to call before any operations) */
      public function ensureInit() : void
      {
         if(!this._fighterObj) { this._fighterObj = {}; }
      }

      /** Merge/update fighters from external XML (overwrites entries previously registered by SWF scan) */
      public function mergeByXML(param1:XML) : void
      {
         var _loc3_:* = undefined;
         var _loc2_:FighterVO = null;
         readCategories(param1,false);
         if(!this._fighterObj)
         {
            this._fighterObj = {};
         }
         for each(_loc3_ in param1.fighter)
         {
            _loc2_ = new FighterVO();
            _loc2_.initByXML(_loc3_);
            this._fighterObj[_loc2_.id] = _loc2_;
         }
      }
   }
}

