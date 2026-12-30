package net.play5d.game.bvn.data
{
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.ctrl.*;
   import net.play5d.game.bvn.interfaces.*;
   import net.play5d.kyo.utils.*;
   import net.play5d.game.bvn.Debugger;
   
   public class ConfigVO
   {
      
      public const key_menu:KeyConfigVO = new KeyConfigVO(0);
      
      public const key_p1:KeyConfigVO = new KeyConfigVO(1);
      
      public const key_p2:KeyConfigVO = new KeyConfigVO(2);
      
      public var select_config:SelectStageConfigVO = new SelectStageConfigVO();
      
      public var AI_level:int = 4;
      
      public var fighterHP:Number = 1;
      
      public var fightTime:int = 60;
      
      public var quality:String = "low";
      
      public var soundVolume:Number = 0.3;
      
      public var bgmVolume:Number = 0.3;
      
      public var keyInputMode:int = 1;
      
       public var INFINITE_ENERGY:Boolean = false;
       
       // 2026-09-09 竞技规则移植（fork=3.3竞技项 win 版，默认值照搬 fork）
       public var isSteelBodyFreeze:Boolean = false;
       
       public var initialQi:Number = 100;
       
       public var allowWankai:Boolean = true;
       
       public var isAllowRepeatAttack:Boolean = false;
       
       public var isChangeSpecialKey:Boolean = true;
       
       /**
        * 拼招（对拼裁决）开关（2026-11-27）。默认 true = 娱乐/默认档开启；
        * 竞技档由 setAllRuleConfig(true) 置 false。详见 doc/clash/plan.md。
        */
       public var clashEnabled:Boolean = true;

       public var cameraMaxSize:Number = 1;
       
       /**
        * 手机端「滤镜效果（实验功能）」（2026-11-12）。
        * 默认 false：旧存档没有该字段时由 KyoUtils.setValueByObject 跳过，保持关闭。
        * 只控制**画面滤镜**（通用 GPU 滤镜代理 + 钢身/金身轮廓视图），
        * 不改钢身状态位、受击/命中染色与全屏非滤镜闪光等战斗效果。
        */
       public var filterEffect:Boolean = false;
       
       /**
        * 全屏特效闪光独立开关（2026-12-30）。
        * 默认 true：新档与缺少该字段的旧存档都保持开启（KyoUtils.setValueByObject 遇缺键跳过）；
        * 只有玩家在镜头设置页明确选 ON/OFF 并 APPLY 后，toSaveObj 才会写出 false 并持久关闭。
        * 只控 Ctrl/EffectCtrl.shine() 这一层全屏闪光；不改画质目标帧率、又不影响伤害、停顿、音效、
        * 震动、滤镜与必杀黑幕/演出。
        */
       public var shineEffect:Boolean = true;
       
       /** 镜头增强总开关（2026-11-18）：false = 完全原版镜头行为（可回退基线） */
       public var camEnhance:Boolean = false;

       /** 镜头距离档位：0=Far 1=Normal 2=Close 3=VeryClose。只换取景，不受总开关约束 */
       public var camDistLevel:int = 1;

       /** 自动缩放（3.7 行为）：按焦点包围盒反推缩放。受 camEnhance 门控 */
       public var camAutoZoom:Boolean = false;

       /** 震屏（3.7 行为）：trauma 平方 + punchZoom 弹簧。受 camEnhance 门控 */
       public var camShake:Boolean = false;

       /** 留白钳制（3.7 keepFrameInView）。受 camEnhance 门控，无独立 UI 行 */
       public var camFrameClamp:Boolean = false;

       public var extendConfig:IExtendConfig;
      
      public function ConfigVO()
      {
         super();
         this.extendConfig = GameInterface.instance.getConfigExtend();
         this.setDefaultConfig(this.key_menu);
         this.setDefaultConfig(this.key_p1);
         this.setDefaultConfig(this.key_p2);
      }
      
      public function setDefaultConfig(keyConfig:KeyConfigVO) : void
      {
         switch(keyConfig.id)
         {
            case 0:
               keyConfig.setKeys(87,83,65,68,74,75,76,85,73,79);
               keyConfig.selects = [74,75,76,85,73,79];
               break;
            case 1:
               keyConfig.setKeys(87,83,65,68,74,75,76,85,73,79);
               break;
            case 2:
               keyConfig.setKeys(38,40,37,39,97,98,99,100,101,102);
         }
      }
      
      public function toSaveObj() : Object
      {
         var o:* = {};
         o.key_p1 = this.key_p1.toSaveObj();
         o.key_p2 = this.key_p2.toSaveObj();
         o.AI_level = this.AI_level;
         o.fighterHP = this.fighterHP;
         o.fightTime = this.fightTime;
         o.quality = this.quality;
         o.keyInputMode = this.keyInputMode;
         o.soundVolume = this.soundVolume;
         o.bgmVolume = this.bgmVolume;
          o.INFINITE_ENERGY = this.INFINITE_ENERGY;
          o.isSteelBodyFreeze = this.isSteelBodyFreeze;
          o.initialQi = this.initialQi;
          o.allowWankai = this.allowWankai;
          o.isAllowRepeatAttack = this.isAllowRepeatAttack;
          o.isChangeSpecialKey = this.isChangeSpecialKey;
          o.clashEnabled = this.clashEnabled;
          o.cameraMaxSize = this.cameraMaxSize;
          o.filterEffect = this.filterEffect;
          o.shineEffect = this.shineEffect;
          o.camEnhance = this.camEnhance;
          o.camDistLevel = this.camDistLevel;
          o.camAutoZoom = this.camAutoZoom;
          o.camShake = this.camShake;
          o.camFrameClamp = this.camFrameClamp;
          if(Boolean(this.extendConfig))
         {
            o.extend_config = this.extendConfig.toSaveObj();
         }
         return o;
      }
      
      public function readSaveObj(o:Object) : void
      {
         this.key_p1.readSaveObj(o.key_p1);
         this.key_p2.readSaveObj(o.key_p2);
         if(Boolean(o.extend_config) && Boolean(this.extendConfig))
         {
            this.extendConfig.readSaveObj(o.extend_config);
         }
         delete o["key_p1"];
         delete o["key_p2"];
         delete o["extend_config"];
         // 2026-12-30：shineEffect 不走特殊分支，交给 setValueByObject 按 Boolean 写回。
         // 旧存档没有该键时不会进入循环，字段保持默认 true（不会变成 false）；
         // 存档里明确写的 false 会被转换为 false 并保持关闭。
         KyoUtils.setValueByObject(this,o);
      }
      
      public function getValueByKey(key:String) : *
      {
         if(key in this)
         {
            return this[key];
         }
         if(Boolean(this.extendConfig))
         {
            try
            {
               return this.extendConfig[key];
            }
            catch(e:Error)
            {
               Debugger.log(e.getStackTrace());
            }
         }
         return null;
      }
      
      public function setValueByKey(key:String, value:*) : void
      {
         if(key in this)
         {
            this[key] = value;
            switch(key)
            {
               case "bgmVolume":
                  SoundCtrl.I.setBgmVolumn(this.bgmVolume);
                  break;
               case "soundVolume":
                  SoundCtrl.I.setSoundVolumn(this.soundVolume);
            }
            return;
         }
         if(Boolean(this.extendConfig))
         {
            try
            {
               this.extendConfig[key] = value;
            }
            catch(e:Error)
            {
               Debugger.log(e);
            }
         }
      }
      
      public function applyConfig() : void
      {
         // 2026-12-30：本层只负责 stage.quality 与初值；FPS_SHINE_EFFECT / 目标帧率 / smoothing / shadow / shake
         // 最终由下方 GameInterface.instance.applyConfig(this)（GameInterfaceManager.applyConfig）统一收口。
         // 两层的 FPS_SHINE_EFFECT 取值保持一致：低=10、中=10、高=15、最高=15（低档不再为 0）。
         switch(this.quality)
         {
            case "low":
               MainGame.I.stage.quality = "low";
               GameConfig.setGameFps(30);
               GameConfig.FPS_SHINE_EFFECT = 10;
               EffectCtrl.EFFECT_SMOOTHING = false;
               break;
            case "medium":
               MainGame.I.stage.quality = "low";
               GameConfig.setGameFps(60);
               GameConfig.FPS_SHINE_EFFECT = 10;
               EffectCtrl.EFFECT_SMOOTHING = false;
               break;
            case "high":
               MainGame.I.stage.quality = "medium";
               GameConfig.setGameFps(60);
               GameConfig.FPS_SHINE_EFFECT = 15;
               EffectCtrl.EFFECT_SMOOTHING = false;
               break;
            case "higher":
               MainGame.I.stage.quality = "high";
               GameConfig.setGameFps(60);
               GameConfig.FPS_SHINE_EFFECT = 15;
               EffectCtrl.EFFECT_SMOOTHING = true;
               break;
            case "best":
               MainGame.I.stage.quality = "high";
               GameConfig.setGameFps(60);
               GameConfig.FPS_SHINE_EFFECT = 15;
               EffectCtrl.EFFECT_SMOOTHING = true;
         }
         GameConfig.INFINITE_ENERGY = this.INFINITE_ENERGY;
         GameInterface.instance.applyConfig(this);
         SoundCtrl.I.setBgmVolumn(this.bgmVolume);
         SoundCtrl.I.setSoundVolumn(this.soundVolume);
      }
      
      /** 当前是否已符合竞技标准（一键切换的判定依据） */
      public function isSportRuleEnabled() : Boolean
      {
         return this.isSteelBodyFreeze && this.initialQi == 100 && !this.allowWankai && !this.isAllowRepeatAttack && !this.isChangeSpecialKey && !this.clashEnabled && this.cameraMaxSize == 1;
      }
      
      /**
       * 一键切换规则：已是竞技标准则切回娱乐，否则切到竞技标准。
       * 只改内存中的 6 个竞技项，保存由 RuleState 的 APPLY / 返回确认触发。
       */
      public function switchAllRuleConfig() : void
      {
         this.setAllRuleConfig(!this.isSportRuleEnabled());
      }
      
      public function setAllRuleConfig(param1:Boolean) : void
      {
         this.initialQi = 100;
         this.cameraMaxSize = 1;
         if(param1)
         {
            this.isSteelBodyFreeze = true;
            this.allowWankai = false;
            this.isAllowRepeatAttack = false;
            this.isChangeSpecialKey = false;
            this.clashEnabled = false;
         }
         else
         {
            this.isSteelBodyFreeze = false;
            this.allowWankai = true;
            this.isAllowRepeatAttack = true;
            this.isChangeSpecialKey = true;
            this.clashEnabled = true;
         }
      }
   }
}
