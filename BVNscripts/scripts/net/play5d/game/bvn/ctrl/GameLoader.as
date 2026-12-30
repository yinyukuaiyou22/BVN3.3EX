package net.play5d.game.bvn.ctrl
{
   import flash.display.*;
   import flash.geom.Point;
   import flash.utils.ByteArray;
   import flash.utils.setTimeout;
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.data.*;
   import net.play5d.game.bvn.fighter.*;
   import net.play5d.game.bvn.map.*;
   import flash.filesystem.File;
   import flash.filesystem.FileMode;
   import flash.filesystem.FileStream;
import net.play5d.game.bvn.mob.utils.ANEFileReader;
import net.play5d.game.bvn.Debugger;
   
   public class GameLoader
   {
      
      private static var _loaderCache:Vector.<Loader> = new Vector.<Loader>();
      
      public function GameLoader()
      {
         super();
      }
      
      public static function loadFighter(fighterId:String, back:Function, fail:Function = null, process:Function = null, customBackParam:Object = null) : void
      {
         var fv:FighterVO = null;
var loadComplete:* = function(param1:DisplayObject):void
          {
             var _loc2_:MovieClip = param1 as MovieClip;
             // —— 新式 main_mc 人物包兼容:优先取库元件 main_mc 类实例作角色主 MC，失败回退旧式 SWF 根 ——
             try
             {
                var _loc3_:Class = param1.loaderInfo.applicationDomain.getDefinition("main_mc") as Class;
                if(_loc3_)
                {
                   _loc2_ = new _loc3_() as MovieClip;
                }
             }
             catch(e:Error) { }
             var _loc4_:FighterMain = new FighterMain(_loc2_);
             _loc4_.data = fv;
             if(back != null)
             {
                if(Boolean(customBackParam))
                {
                   back(_loc4_,customBackParam);
                }
                else
                {
                   back(_loc4_);
                }
                back = null;
             }
          };
         fv = FighterModel.I.getFighter(fighterId,true);
         if(!fv)
         {
            Debugger.log("GameLoader.loadFighter :: ID不存在:",fighterId);
            if(fail != null)
            {
               fail("角色ID错误");
            }
            return;
         }
         loadSWF(fv.fileUrl,loadComplete,fail,process);
      }
      
      public static function loadAssister(fighterId:String, back:Function, fail:Function = null, process:Function = null, customBackParam:Object = null) : void
      {
         var fv:FighterVO = null;
         var loadComplete:* = function(param1:DisplayObject):void
         {
            var _loc2_:Assister = new Assister(param1 as MovieClip);
            _loc2_.data = fv;
            if(back != null)
            {
               if(Boolean(customBackParam))
               {
                  back(_loc2_,customBackParam);
               }
               else
               {
                  back(_loc2_);
               }
               back = null;
            }
         };
         fv = AssisterModel.I.getAssister(fighterId,true);
         if(!fv)
         {
            Debugger.log("GameLoader.loadAssister :: ID不存在:",fighterId);
            if(fail != null)
            {
               fail("角色ID错误");
            }
            return;
         }
         loadSWF(fv.fileUrl,loadComplete,fail,process);
      }
      
      public static function loadMap(mapId:String, back:Function, fail:Function = null, process:Function = null, customBackParam:Object = null) : void
      {
         var mv:MapVO = null;
         var loadComplete:* = function(param1:DisplayObject):void
         {
            var _loc2_:MapMain = new MapMain(param1 as Sprite);
            _loc2_.data = mv;
            if(back != null)
            {
               if(Boolean(customBackParam))
               {
                  back(_loc2_,customBackParam);
               }
               else
               {
                  back(_loc2_);
               }
               back = null;
            }
         };
         mv = MapModel.I.getMap(mapId);
         if(!mv)
         {
            Debugger.log("GameLoader.loadMap :: ID不存在:",mapId);
            if(fail != null)
            {
               fail("场景ID错误");
            }
            return;
         }
         loadSWF(mv.fileUrl,loadComplete,fail,process);
      }
      
      public static function dispose() : void
      {
         var _loc1_:* = undefined;
         _loc1_ = null;
         while(Boolean(_loaderCache.length))
         {
            _loc1_ = _loaderCache.shift();
            try
            {
               _loc1_.unloadAndStop(true);
            }
            catch(e:Error)
            {
               Debugger.log("GameLoader ::",e);
               _loc1_.unload();
            }
         }
      }
      
      private static function loadSWF(url:String, back:Function, fail:Function = null, process:Function = null) : void
      {
         var loadComplete:* = function(param1:Loader):void
         {
            if(back != null)
            {
               back(param1.content);
               back = null;
            }
            _loaderCache.push(param1);
         };
         var loadIOError:* = function():void
         {
            Debugger.log("GameLoader.loadSWF :: 找不到文件:",url);
            if(fail != null)
            {
               fail("加载场景文件错误");
            }
         };
         AssetManager.I.loadSWF(url,loadComplete,loadIOError,process);
      }

      /** Scan external app-storage://BVN/assets/fighter/ and register in FighterModel (appended after built-in) */
      public static function scanExternalFighters() : void
      {
         var basePath:String = ANEFileReader.resolveExternalPath("fighter") + "/";
         Debugger.log("[GameLoader] Scanning external fighters:", basePath);
         if(!ANEFileReader.I.exists(basePath))
         {
            Debugger.log("[GameLoader] External fighter path not found, skipping.");
            return;
         }
         var files:Array = ANEFileReader.I.listDir(basePath);
         if(!files || files.length == 0)
         {
            Debugger.log("[GameLoader] No external fighters found.");
            return;
         }
         for each(var fileName:String in files)
         {
            if(fileName.indexOf(".swf") == -1) continue;
            var fighterId:String = fileName.replace(".swf", "");
            var fullPath:String = basePath + fileName;
            // check if already registered (built-in takes precedence)
            var existing:FighterVO = FighterModel.I.getFighter(fighterId);
            if(existing)
            {
               Debugger.log("[GameLoader] External fighter skipped (already registered):", fighterId);
               continue;
            }
            // create minimal FighterVO for external fighter
            var vo:FighterVO = new FighterVO();
            vo.id = fighterId;
            vo.name = fighterId;
            vo.comicType = 0;
            vo.fileUrl = fullPath;
            vo.startFrame = 1;
            vo.faceUrl = "";
            vo.faceBigUrl = "";
            vo.faceBarUrl = "";
            vo.faceWinUrl = "";
            vo.contactFriends = [];
            vo.contactEnemys = [];
            vo.says = [];
            vo.bgm = "";
            vo.bgmRate = 0;
            // register in model (appended after built-in)
            var allFighters:Object = FighterModel.I.getAllFighters();
            allFighters[fighterId] = vo;
            Debugger.log("[GameLoader] Registered external fighter:", fighterId, "from", fullPath);
         }
         Debugger.log("[GameLoader] External fighter scan complete. Found:", files.length, "files");
      }

      /** Scan external app-storage://BVN/assets/map/ and register in MapModel (appended after built-in) */
      public static function scanExternalMaps() : void
      {
         var basePath:String = ANEFileReader.resolveExternalPath("map") + "/";
         Debugger.log("[GameLoader] Scanning external maps:", basePath);
         if(!ANEFileReader.I.exists(basePath))
         {
            Debugger.log("[GameLoader] External map path not found, skipping.");
            return;
         }
         var files:Array = ANEFileReader.I.listDir(basePath);
         if(!files || files.length == 0)
         {
            Debugger.log("[GameLoader] No external maps found.");
            return;
         }
         var mapArray:Array = MapModel.I.getAllMaps();
         for each(var fileName:String in files)
         {
            if(fileName.indexOf(".swf") == -1) continue;
            var mapId:String = fileName.replace(".swf", "");
            var fullPath:String = basePath + fileName;
            // check if already registered
            var existing:MapVO = MapModel.I.getMap(mapId);
            if(existing)
            {
               Debugger.log("[GameLoader] External map skipped (already registered):", mapId);
               continue;
            }
            var mv:MapVO = new MapVO();
            mv.id = mapId;
            mv.name = mapId;
            mv.fileUrl = fullPath;
            mv.picUrl = "";
            mv.bgm = "";
            mapArray.push(mv);
            Debugger.log("[GameLoader] Registered external map:", mapId, "from", fullPath);
         }
         Debugger.log("[GameLoader] External map scan complete.");
      }

      /** Ensure external asset directory structure exists (create if missing).
       *  AIR File API only (ANE disabled): EXTERNAL_BASE must point at a directory the
       *  app is allowed to create — Android/media/<pkg>/... , not Android/data/<pkg>/... */
      public static function ensureExternalDirs() : void
      {
         var basePath:String = ANEFileReader.EXTERNAL_BASE;
         var dirs:Array = ["fighter", "map", "face", "bgm", "config"];
         var failed:Array = [];
         for each(var d:String in dirs)
         {
            var fullPath:String = basePath + d;
            if(!ANEFileReader.I.createDirectory(fullPath))
            {
               failed.push(d);
            }
         }
         if(failed.length == 0)
         {
            Debugger.log("[GameLoader] External dirs ensured at:", basePath);
         }
         else
         {
            Debugger.warn("[GameLoader] External dirs FAILED at:", basePath,
                          "missing:", failed.join(","),
                          "— EXTERNAL_BASE must be an app-creatable dir (Android/media/<pkg>/)");
         }
      }

      /** Unified entry: scan external assets (deferred to avoid blocking startup) */
      public static function scanExternalAssets() : void
      {
         trace("[GameLoader] External scan queued (non-blocking)");
         var doScan:Function = function():void {
            try {
               ensureExternalDirs();
               scanExternalFighters();
               scanExternalMaps();
               trace("[GameLoader] External scan complete");
            } catch(e:Error) {
               trace("[GameLoader] External scan error:", e.message);
            }
         };
         flash.utils.setTimeout(doScan, 2000);
      }

      /** Load and merge external config XMLs (deferred, non-blocking) */
      public static function loadExternalConfigs() : void
      {
         trace("[GameLoader] External config loading queued (non-blocking)");
         flash.utils.setTimeout(function():void {
            try {
               _loadExternalConfigsImpl();
               trace("[GameLoader] External config loading complete");
            } catch(e:Error) {
               trace("[GameLoader] External config error:", e.message);
            }
         }, 3000);
      }

      /** Synchronous fallback: load ALL external configs immediately and call back.
       *  Used when APK configs are missing — blocks startup until external data is ready. */
      /** [PERF 临时探针 2026-10-10] 立即落盘，绕过 Debugger 缓冲；定位完删除 */
      public static function perf(msg:String) : void
      {
         try
         {
            var pf:File = File.applicationStorageDirectory.resolvePath("perf2.txt");
            var pfs:FileStream = new FileStream();
            pfs.open(pf, FileMode.APPEND);
            pfs.writeUTFBytes("+" + flash.utils.getTimer() + "  " + msg + "\n");
            pfs.close();
         }
         catch(e:Error) {}
      }

      public static function loadExternalConfigsNow(onComplete:Function) : void
      {
         perf("loadExtConfigsNow begin");
         trace("[GameLoader] External config loading NOW (merge before select)...");
         Debugger.log("[GameLoader] loadExternalConfigsNow start, ANE=", ANEFileReader.I.hasANE, "base=", ANEFileReader.EXTERNAL_BASE);
         try {
            // Ensure model backing stores are initialized so scans don't crash
            FighterModel.I.ensureInit();
            AssisterModel.I.ensureInit();
            MapModel.I.ensureInit();
            MessionModel.I.ensureInit();
            perf("models ok");
            // Run scan + config load synchronously
            ensureExternalDirs();
            perf("dirs ok");
            scanExternalFighters();
            perf("fighters ok");
            scanExternalMaps();
            perf("maps ok");
            _loadExternalConfigsImpl();
            perf("configsImpl ok");
            trace("[GameLoader] External config loading complete");
         } catch(e:Error) {
            trace("[GameLoader] External config error:", e.message);
         }
         perf("before onComplete");
         if(onComplete != null) onComplete();
         perf("after onComplete");
      }

      private static function _loadExternalConfigsImpl() : void
      {
         var basePath:String = ANEFileReader.resolveExternalPath("config") + "/";
         Debugger.log("[GameLoader] Loading external configs from:", basePath);
         if(!ANEFileReader.I.exists(basePath))
         {
            Debugger.log("[GameLoader] External config path not found, skipping.");
            return;
         }
         // Try to load and merge each config XML
         tryLoadExternalXML(basePath, "fighter.xml", function(xml:XML):void {
            FighterModel.I.mergeByXML(xml);
            Debugger.log("[GameLoader] External fighter.xml merged.");
         });
         tryLoadExternalXML(basePath, "assist.xml", function(xml:XML):void {
            AssisterModel.I.mergeByXML(xml);
            Debugger.log("[GameLoader] External assist.xml merged.");
         });
         // select.xml is the authoritative character index. It must be merged
         // before SelectFighterStage builds its list, together with fighter.xml.
         tryLoadExternalXML(basePath, "select.xml", function(xml:XML):void {
            GameData.I.config.select_config.setByXML(xml);
            appendMissingExternalFightersToSelect();
            Debugger.log("[GameLoader] External select.xml merged (selection index ready).");
         });
         tryLoadExternalXML(basePath, "map.xml", function(xml:XML):void {
            MapModel.I.mergeByXML(xml);
            Debugger.log("[GameLoader] External map.xml merged.");
         });
         tryLoadExternalXML(basePath, "mission.xml", function(xml:XML):void {
            MessionModel.I.mergeByXML(xml);
            Debugger.log("[GameLoader] External mission.xml merged.");
         });
      }

      /** Ensure scanned/XML-only fighters are selectable even when external select.xml omits them. */
      private static function appendMissingExternalFightersToSelect() : void
      {
         var list:SelectCharListConfigVO = GameData.I.config.select_config.charList;
         if(!list) return;
         var seen:Object = {};
         for each(var item:SelectCharListItemVO in list.list)
         {
            if(item && item.fighterID) seen[item.fighterID] = true;
         }
         var appendY:int = 0;
         for each(item in list.list) if(item && item.y >= appendY) appendY = item.y + 1;
         // 2026-11-12：追加必须按当前排版网格（HCount 列/行）顺序填充。
         // 原先固定 x=0、只递增 y ⇒ 所有被追加的角色排成一根竖列，
         // 与「5 列 × 7 行」的页布局对不上（真机表现为第一页边缘多出一个孤立头像）。
         var hc:int = list.HCount > 0 ? list.HCount : 5;
         var lastRow:int = -1;
         var lastCol:int = hc - 1;
         for each(item in list.list)
         {
            if(!item) continue;
            if(item.y > lastRow || (item.y == lastRow && item.x > lastCol))
            {
               lastRow = item.y;
               lastCol = item.x;
            }
         }
         if(lastRow < 0)
         {
            lastRow = 0;
            lastCol = hc - 1;
         }
         // 预先取「第 0 行各列」的实际 offset。它已经含了
         // <row offset="435,0"> 与 <item offset="-135,0"> 的合成值，
         // 直接复用才能让追加行与原生行落在同一竖列上。
         var colOffMap:Object = {};
         for each(item in list.list)
         {
            if(item && item.y == 0 && item.offset && colOffMap[item.x] == null)
            {
               colOffMap[item.x] = item.offset;
            }
         }
         var added:int = 0;
         for each(var fighter:FighterVO in FighterModel.I.getAllFighters())
         {
            if(!fighter || !fighter.id || seen[fighter.id]) continue;
            // 下一格：满 hc 个就换行
            lastCol++;
            if(lastCol >= hc)
            {
               lastCol = 0;
               lastRow++;
            }
            // 2026-11-12：列偏移必须复用第 0 行同列的 offset。
            // 之前硬编码 [0,-135,-271,-406,-539] 只补了 <item offset>，
            // 漏掉每行开头的 <row offset="435,0"> ⇒ 追加出来的整块偏左
            // （真机现象：「后面几页变成左边了要右边的」）。
            list.list.push(new SelectCharListItemVO(lastCol,lastRow,fighter.id,colOffMap[lastCol] as Point));
            seen[fighter.id] = true;
            added++;
            Debugger.log("[GameLoader] External fighter appended to select index:", fighter.id, "cell", lastCol + "," + lastRow);
         }
         if(added > 0 && list.VCount < 8) list.VCount = 8;
      }

      /** Helper: load a single external XML and call back, silently skip if missing */
      private static function tryLoadExternalXML(basePath:String, fileName:String, back:Function) : void
      {
         var fullPath:String = basePath + fileName;
         perf("xml " + fileName + " exists?");
         if(!ANEFileReader.I.exists(fullPath))
         {
            Debugger.log("[GameLoader] External config missing:", fullPath);
            return;
         }
         try
         {
            var ba:ByteArray = ANEFileReader.I.readBytes(fullPath);
            if(ba && ba.length > 0)
            {
               ba.position = 0;
               perf("xml " + fileName + " read " + ba.length);
               var xmlStr:String = ba.readUTFBytes(ba.length);
               var xml:XML = new XML(xmlStr);
               perf("xml " + fileName + " parsed, merging");
               back(xml);
               perf("xml " + fileName + " merged");
               Debugger.log("[GameLoader] External config loaded:", fileName);
            }
         }
         catch(e:Error)
         {
            Debugger.log("[GameLoader] Failed to parse external config:", fileName, e.message);
         }
      }

      /** Load fighter from absolute file path via ANEFileReader */
      public static function loadFighterFromPath(path:String, back:Function, fail:Function = null) : void
      {
         Debugger.log("[GameLoader.loadFighterFromPath]", path);
         var ba:ByteArray = ANEFileReader.I.readBytes(path);
         if(!ba)
         {
            Debugger.log("[GameLoader.loadFighterFromPath] FAILED: null bytes");
            if(fail != null) fail("File not found: " + path);
            return;
         }
         ba.position = 0;
         Debugger.log("[GameLoader.loadFighterFromPath] loaded", ba.length, "bytes");
         var loader:Loader = new Loader();
          loader.contentLoaderInfo.addEventListener("complete", function(e:*):void
          {
             var mc:MovieClip = loader.content as MovieClip;
             // —— 新式 main_mc 人物包兼容:优先取库元件 main_mc 类实例作角色主 MC，失败回退旧式 SWF 根 ——
             try
             {
                var cls:Class = loader.contentLoaderInfo.applicationDomain.getDefinition("main_mc") as Class;
                if(cls)
                {
                   mc = new cls() as MovieClip;
                }
             }
             catch(err:Error) { }
             var fm:FighterMain = new FighterMain(mc);
             Debugger.log("[GameLoader.loadFighterFromPath] SWF parsed, FighterMain created");
             if(back != null) back(fm);
          });
         loader.loadBytes(ba);
         _loaderCache.push(loader);
      }
   }
}
