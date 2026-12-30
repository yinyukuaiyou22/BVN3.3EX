package net.play5d.game.bvn.interfaces
{
   public class GameInterface
   {
      
      public static var instance:IGameInterface;
      
      public function GameInterface()
      {
         super();
      }
      
      /**
       * 主菜单数据（唯一来源 = GameInterface.instance.getGameMenu()）。
       *
       * 2026-10-27：这里原本是一份**静态兜底列表**，但 launch.as 无条件执行
       * `GameInterface.instance = new GameInterfaceManager()`，而全仓只有那一个 IGameInterface
       * 实现 ⇒ 运行时这条兜底路径永远不走，而且内容比实装列表更旧（无 EXIT GAME、无换人模式、
       * OPTION 不带子项）。只改这份列表不会产生任何界面变化 —— 属于静默陷阱，故改为委托。
       */
      public static function getDefaultMenu() : Array
      {
         if(!instance)
         {
            return [];
         }
         var menu:Array = instance.getGameMenu();
         return menu ? menu : [];
      }
   }
}

