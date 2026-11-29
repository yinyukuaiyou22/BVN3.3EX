package net.play5d.game.bvn.fighter.ctrler
{
   import flash.display.*;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.ctrl.*;
   import net.play5d.game.bvn.ctrl.game_ctrls.*;
   import net.play5d.game.bvn.data.*;
   import net.play5d.game.bvn.fighter.*;
   import net.play5d.game.bvn.fighter.events.*;
   import net.play5d.game.bvn.fighter.models.HitVO;
   import net.play5d.game.bvn.fighter.vos.*;
   import net.play5d.game.bvn.interfaces.*;
   
   public class FighterMcCtrler
   {
      
      public var effectCtrler:FighterEffectCtrl;
      
      private var _actionCtrler:IFighterActionCtrl;
      
      private var _mc:FighterMC;
      
      private var _fighter:FighterMain;
      
      private var _action:FighterAction = new FighterAction();
      
      private var _doingAction:String;
      
      private var _doingAirAction:String;
      
      private var _isFalling:Boolean;
      
      private var _jumpDelayFrame:int = 0;
      
      private var _hurtHoldFrame:int = 0;

      // 卡死诊断：持续受伤态累计帧数(超出阈值 force resume); 诊断用日志加 safety net
      private var _hurtStuckFrame:int = 0;

      private var _defenseHoldFrame:int = 0;
      
      private var _beHitGap:int;
      
      private var _doActionFrame:int;
      
      /** 当前动作的起手渲染帧号（拼招「后出」判据） */
      private var _actionStartFrame:int = 0;
      
      /** 拼招纽带窗口剩余（30Hz 拍） */
      private var _clashLinkFrame:int = 0;
      
      /** 拼招卡死诊断：连续处于 isDefenseHiting 的拍数 */
      private var _defHitStreak:int = 0;

      /** 拼招卡死诊断：双方同时处于防御(20)的连续拍数 */
      private var _guardStuckStreak:int = 0;

      /** 拼招卡死诊断：上一拍记录的 actionState（GUARD-ENTER/EXIT 用） */
      private var _lastDiagState:int = -1;

      /** 拼招卡死诊断：P2 日志节流计数 */
      private var _holdLogTick:int = 0;

      /** 拼招弹开窗口（30Hz 拍）：只封输入、不接管动画，归零时强制收招（2026-11-29） */
      private var _clashRecoilFrame:int = 0;

      private var _isTouchFloor:Boolean = true;
      
      private var _isDefense:Boolean;
      
      private var _defenseFrameDelay:int = 0;
      
      private var _moveTargetParam:MoveTargetParamVO;

      /** 吸附因目标进入击飞态被强制结束后，本次招式内忽略后续 moveTarget 调用（防角色包每帧重设）。 */
      private var _moveTargetLocked:Boolean = false;
      
      private var _hurtDownFrame:int;
      
      private var _ghostStepIng:Boolean;
      
      /**
       * 2026-10-30：换人模式空中换人的「外部时停」标志。
       *
       * 换人时停借的是 EffectCtrl.ghostStep（黑幕 + justRender），而 justRender 每帧会对目标调
       * FighterMain.render() → 本函数。若不像角色自己的鬼步那样短路，冻结的 0.4 秒里控制器
       * 仍会读输入、跑 renderAirAction —— 玩家按着「上/跳」就会持续起跳，表现为换人后往上飘。
       */
      private var _tagFreezeIng:Boolean;
      
      private var _ghostStepFrame:int;
      
      private var _autoDirectFrame:int;
      
      private var _justDefenseFrame:int;
      
      private var _ghostType:int = 0;
      
       private var _justHurtResume:Boolean;
       
       // 2026-09-09 竞技规则移植：防重复连状态（fork 3.3竞技项 同名字段）
       public var doActionTimes:uint = 1;
       
       public var beHitActions:Object = null;
       
       private var _hasBadAction:Boolean = false;
       
       private var _lastHurtActionTimes:uint = 0;
       
       public function FighterMcCtrler(param1:FighterMain)
      {
         super();
         this._fighter = param1;
      }
      
      public function destory() : void
      {
         if(Boolean(this._actionCtrler))
         {
            this._actionCtrler.destory();
            this._actionCtrler = null;
         }
         if(Boolean(this._mc))
         {
            this._mc.destory();
            this._mc = null;
         }
         this._fighter = null;
         this._action = null;
         this._moveTargetParam = null;
         this.effectCtrler = null;
      }
      
      public function getAction() : FighterAction
      {
         return this._action;
      }
      
      public function getFighterMc() : FighterMC
      {
         return this._mc;
      }
      
      public function getCurAction() : String
      {
         if(this._doingAirAction != null)
         {
            return this._doingAirAction;
         }
         return this._doingAction;
      }

      // 卡死诊断：暴露给 Debugger 面板的 3 个状态字段（仅读取，不修改逻辑）
      public function getHurtHoldFrame() : int { return this._hurtHoldFrame; }
      public function getHurtStuckFrame() : int { return this._hurtStuckFrame; }
      public function getIsHurting() : Boolean { return Boolean(this._action) && this._action.isHurting; }
      
      public function setActionCtrler(param1:IFighterActionCtrl) : void
      {
         this._actionCtrler = param1;
      }
      
      /** 换人模式：外部时停期间封输入（由 TagModeCtrler 开关，结束时务必复位） */
      public function setTagFreeze(param1:Boolean) : void
      {
         this._tagFreezeIng = param1;
      }
      
      public function get isTagFreezeIng() : Boolean
      {
         return this._tagFreezeIng;
      }
      
      public function setMc(param1:FighterMC) : void
      {
         this._mc = param1;
         this.idle();
      }
      
      public function setSteelBody(param1:Boolean, param2:Boolean = false) : void
      {
         this._fighter.isSteelBody = param1;
         this._fighter.isSuperSteelBody = param1 && param2;
         if(param1)
         {
            this.effectCtrler.startGlow(param2 ? 16776960 : 16777215);
         }
         else
         {
            this.effectCtrler.endGlow();
         }
      }
      
      public function addQi(param1:Number) : void
      {
         this._fighter.addQi(param1);
      }
      
      public function idle(param1:String = "站立") : void
      {
         var _loc2_:Boolean = false;
         if(FighterActionState.isHurting(this._fighter.actionState))
         {
            this._justHurtResume = true;
         }
         // 2026-11-27：收状态要连 FighterMC 的击飞状态机一起收。_action.clearState() 只清
         // FighterAction.isHurtFlying，清不掉 _hurtFlyState；renderAnimate 每帧仍会跑 renderHurtFly，
         // 把「击飞中再吃非击倒」的角色继续往击飞_弹上顶（飞天）。goFrame 不碰这个变量。
         this._mc.stopHurtFly();
         // 2026-10-21：僵直计时器必须随状态一起归零。
         // 原先 idle() 只清 isHurting/_action，却完全不碰 _hurtHoldFrame，残留值会让下一次受击的
         // 递减基线错乱，也会让「僵直归零」这条判据失真。
         this._hurtHoldFrame = 0;
         this._hurtStuckFrame = 0;
         this.endAct();
         this._doingAction = null;
         this._doingAirAction = null;
         this._moveTargetLocked = false;
         this.setSteelBody(false);
         this._justDefenseFrame = 0.1 * GameConfig.FPS_GAME;
         this.effectCtrler.endShadow();
         this.effectCtrler.endShake();
         this._action.clearAction();
         this._action.clearState();
         this._fighter.actionState = 0;
         this._fighter.isAllowBeHit = !this._justHurtResume;
         this._fighter.isApplyG = true;
         this._fighter.isCross = false;
         this._fighter.hurtHit = null;
         this._fighter.defenseHit = null;
         this._fighter.clearHurtHits();
         this._fighter.getDisplay().visible = true;
         this._isDefense = false;
         this._autoDirectFrame = 0;
         if(!this._isTouchFloor)
         {
            this.fall();
         }
         else
         {
            _loc2_ = true;
            this._fighter.setVelocity(0,0);
            if(param1 == "站立")
            {
               _loc2_ = false;
               this._action.jumpTimes = this._fighter.jumpTimes;
               this._action.airHitTimes = this._fighter.airHitTimes;
               this.setAllAct();
            }
            this._mc.goFrame(param1,_loc2_);
         }
         this.hurtActionClear();
      }
      
      public function loop(param1:String) : void
      {
         this._mc.goFrame(param1);
      }
      
      public function stop() : void
      {
         this._mc.stopRenderMainAnimate();
      }
      
      public function dash(param1:Number = 3) : void
      {
         this._action.isDashing = true;
         this._fighter.setVelocity(this._fighter.speed * param1 * this._fighter.direct,0);
         this._fighter.setDamping(0,0);
         this._fighter.isCross = true;
         this._fighter.isAllowBeHit = false;
      }
      
      public function dashStop(param1:Number = 0.5) : void
      {
         var _loc2_:Number = Number(this._fighter.getVecX());
         var _loc3_:Number = Math.abs(_loc2_) * param1;
         this._fighter.setDamping(_loc3_);
         this._fighter.isAllowBeHit = true;
         this._fighter.actionState = 0;
         this._action.clearAction();
         this._action.isDashing = false;
         this._fighter.isCross = false;
      }
      
      public function setAllAct() : void
      {
         this.setMove();
         this.setDefense();
         this.setJump();
         this.setJumpDown();
         this.setDash();
         this.setAttack();
         this.setSkill1();
         this.setSkill2();
         this.setZhao1();
         this.setZhao2();
         this.setZhao3();
         this.setCatch1();
         this.setCatch2();
         this.setBisha();
         this.setBishaUP();
         this.setBishaSUPER();
         this.setWankai();
      }
      
      public function setAirAllAct() : void
      {
         this.setDash();
         this.setAttackAIR();
         this.setSkillAIR();
         this.setBishaAIR();
         this.setAirMove(true);
      }
      
      /**
       * 拼招赢家：开启「全技能纽带」窗口。窗口内每帧在 render() 里重放动作槽，
       * doAction 起手即消费（见 doc/clash/plan.md §6.5）。
       */
      public function grantClashLink() : void
      {
         this._clashLinkFrame = GameConfig.CLASH_LINK_TICKS;
      }
      
      public function clearClashLink() : void
      {
         this._clashLinkFrame = 0;
         this._clashRecoilFrame = 0;
      }
      
      /** 只开放技能槽，不动移动/跳跃/防御/瞬步/万解/摔技；缺帧由各 setXxx 的 checkFrame 静默跳过。 */
      public function setClashLinkAct(param1:Boolean) : void
      {
         if(param1)
         {
            this.setAttackAIR();
            this.setSkillAIR();
         }
         else
         {
            this.setAttack();
            this.setSkill1();
            this.setSkill2();
            this.setZhao1();
            this.setZhao2();
            this.setZhao3();
         }
      }
      
      public function getActionStartFrame() : int
      {
         return this._actionStartFrame;
      }
      
      /**
       * 拼招输家：打防效果。与 doDefenseHit 同口径（5% 掉血 / 扣气 / 硬直 / 后退 / 气不足破防），
       * 但**不要求处于防御态**——拼招时输家多半还在出招（见 §6.6）。
       */
      public function doClashGuard(param1:HitVO, param2:Rectangle) : void
      {
         var _loc3_:int = 0;
         var _loc4_:Number = NaN;
         var _loc5_:Number = NaN;
         this._fighter.loseHp(param1.getDamage() * GameConfig.DEFENSE_LOSE_HP_RATE);
         if(Boolean(this._fighter.isAlive) && Boolean(GameLogic.checkFighterDie(this._fighter)))
         {
            FighterEventDispatcher.dispatchEvent(this._fighter,"DIE");
            this._fighter.isAlive = false;
            this.doHurt(param1,param2);
            return;
         }
         this._fighter.defenseHit = param1;
         if(param1.isBreakDef)
         {
            _loc3_ = 90;
         }
         else
         {
            _loc3_ = param1.getDamage() / 5;
            if(_loc3_ > 50)
            {
               _loc3_ = 50;
            }
         }
         if(!this._fighter.hasEnergy(_loc3_,false))
         {
            this.doBreakDefense(param1,param2);
            this._fighter.lockClashGuard(GameConfig.CLASH_GUARD_HOLD_MAX);
            return;
         }
         this._fighter.useEnergy(_loc3_);
         this._beHitGap = param1.hurtType == 1 ? 8 : 4;
         this._fighter.isAllowBeHit = false;
         _loc4_ = param1.hitx;
         if(Boolean(param1.owner))
         {
            _loc4_ *= param1.owner.direct;
         }
         this._action.isDefenseHiting = true;
         _loc5_ = param1.hurtType == 0 ? param1.hurtTime / 1000 * GameConfig.FPS_GAME / 5 : GameConfig.CLASH_GUARD_HOLD_MAX;
         if(_loc5_ < GameConfig.CLASH_GUARD_HOLD_MIN)
         {
            _loc5_ = GameConfig.CLASH_GUARD_HOLD_MIN;
         }
         if(_loc5_ > GameConfig.CLASH_GUARD_HOLD_MAX)
         {
            _loc5_ = GameConfig.CLASH_GUARD_HOLD_MAX;
         }
         this._defenseHoldFrame = _loc5_;
         this._fighter.setVelocity(_loc4_,0);
         this._fighter.setDamping(1,0);
         this._fighter.lockClashGuard(Math.round(_loc5_));
         if(Boolean(param2))
         {
            EffectCtrl.I.doDefenseEffect(param1,param2,this._fighter.defenseType);
         }
      }
      
      /**
       * 拼招同时出：双方弹开。不扣血、不扣气、不给纽带，只后退 + 短暂判定压制（见 §6.7）。
       */
      public function doClashRecoil(param1:FighterMain, param2:Rectangle, param3:HitVO) : void
      {
         var _loc4_:Number = Boolean(param1) && param1.x < this._fighter.x ? 1 : -1;
         // 打平：双方各吃对方这一下的伤害，但钳到至少剩 1 血 —— 拼招不致命（2026-11-27 用户定）。
         this.applyClashTieDamage(param3);
         // 2026-11-29：不再借 isDefenseHiting —— render() 见它会调 renderDefense(false,true)，
         // 方向不符时 setDefenseAction 会把 MC 切到「防御」循环，而 _doingAction/actionState
         // 仍是原招式，永远等不到 idle() ⇒ 永久卡在防御姿态（日志实证 st=11 act=招1 dh=true）。
         // 改成独立弹开窗口：只封输入、不动动画，计时结束统一收招。
         this._clashRecoilFrame = GameConfig.CLASH_RECOIL_FRAMES;
         this._beHitGap = GameConfig.CLASH_RECOIL_FRAMES;
         this._fighter.isAllowBeHit = false;
         this._fighter.setVelocity(_loc4_ * GameConfig.CLASH_RECOIL_SPEED,0);
         this._fighter.setDamping(1,0);
         this._fighter.lockClashGuard(GameConfig.CLASH_RECOIL_FRAMES);
         if(Boolean(param2) && Boolean(param3))
         {
            EffectCtrl.I.doClashEffect(param3,param2,this._fighter.defenseType);
         }
         // P1 探针：弹开瞬间的状态快照（GameConfig.DIAG_CLASH_STUCK 才写）
         if(GameConfig.DIAG_CLASH_STUCK)
         {
            try
            {
               Debugger.log("[CLASH-RECOIL] id=" + this._fighter.id + " st=" + this._fighter.actionState + " act=" + this._doingAction + " dh=" + this._action.isDefenseHiting + " hold=" + this._defenseHoldFrame + " hittable=" + this._fighter.isAllowBeHit + " dfl=" + this._isDefense + " dfs=" + this._action.isDefensing + " vx=" + this._fighter.getVecX() + " damp=" + this._fighter.getDampingX() + " dir=" + this._fighter.direct + " hp=" + Math.round(this._fighter.hp) + " qi=" + Math.round(this._fighter.qi));
            }
            catch(eRecoilLog:Error)
            {
            }
         }
      }
      
      /** 打平伤害：按对方这一下的面板伤害扣血，扣完若不足 1 血则退回 1（本就 ≤1 则不变）。 */
      private function applyClashTieDamage(param1:HitVO) : void
      {
         if(param1 == null)
         {
            return;
         }
         var _loc2_:Number = param1.getDamage();
         if(_loc2_ <= 0)
         {
            return;
         }
         var _loc3_:Number = this._fighter.hp;
         this._fighter.loseHp(_loc2_);
         if(this._fighter.hp < 1)
         {
            this._fighter.hp = _loc3_ > 1 ? 1 : _loc3_;
         }
      }

      public function setAirMove(param1:Boolean) : void
      {
         this._action.airMove = param1;
      }
      
      public function setMove() : void
      {
         this.setMoveLeft();
         this.setMoveRight();
      }
      
      public function setMoveLeft() : void
      {
         this._action.moveLeft = "走";
      }
      
      public function setMoveRight() : void
      {
         this._action.moveRight = "走";
      }
      
      public function setDefense() : void
      {
         this._action.defense = "防御";
      }
      
      public function setJump(param1:String = "跳") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.jump = param1;
      }
      
      public function setJumpQuick(param1:String = "跳") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.jumpQuick = param1;
      }
      
      public function setJumpDown(param1:String = "落") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.jumpDown = param1;
      }
      
      public function setDash(param1:String = "瞬步") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.dash = param1;
      }
      
      public function setAttack(param1:String = "砍1") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.attack = param1;
      }
      
      public function setSkill1(param1:String = "砍技1") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.skill1 = param1;
      }
      
      public function setSkill2(param1:String = "砍技2") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.skill2 = param1;
      }
      
      public function setZhao1(param1:String = "招1") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.zhao1 = param1;
      }
      
      public function setZhao2(param1:String = "招2") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.zhao2 = param1;
      }
      
      public function setZhao3(param1:String = "招3") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.zhao3 = param1;
      }
      
      public function setCatch1(param1:String = "摔1") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.catch1 = param1;
      }
      
      public function setCatch2(param1:String = "摔2") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.catch2 = param1;
      }
      
      public function setBisha(param1:String = "必杀", param2:int = 100) : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.bisha = param1;
         this._action.bishaQi = GameConfig.INFINITE_ENERGY ? 0 : param2;
      }
      
      public function setBishaUP(param1:String = "上必杀", param2:int = 100) : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.bishaUP = param1;
         this._action.bishaUPQi = GameConfig.INFINITE_ENERGY ? 0 : param2;
      }
      
      public function setBishaSUPER(param1:String = "超必杀", param2:int = 300) : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.bishaSUPER = param1;
         this._action.bishaSUPERQi = GameConfig.INFINITE_ENERGY ? 0 : param2;
      }
      
      public function setAttackAIR(param1:String = "跳砍") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.attackAIR = param1;
      }
      
      public function setSkillAIR(param1:String = "跳招") : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.skillAIR = param1;
      }
      
      public function setBishaAIR(param1:String = "空中必杀", param2:int = 100) : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.bishaAIR = param1;
         this._action.bishaAIRQi = GameConfig.INFINITE_ENERGY ? 0 : param2;
      }
      
      public function setTouchFloor(param1:String = "落地", param2:Boolean = true) : void
      {
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         this._action.touchFloor = param1;
         this._action.touchFloorBreakAct = param2;
      }
      
      public function setWankai() : void
      {
         if(this._mc.checkFrame("万解"))
         {
            this._action.waiKai = "万解";
         }
         if(this._mc.checkFrame("万解W"))
         {
            this._action.waiKaiW = "万解W";
         }
         if(this._mc.checkFrame("万解S"))
         {
            this._action.waiKaiS = "万解S";
         }
      }
      
      public function setHitTarget(param1:String, param2:String) : void
      {
         this._action.hitTarget = param2;
         this._action.hitTargetChecker = param1;
      }
      
      public function setHurtAction(param1:String) : void
      {
         this._action.hurtAction = param1;
         this._fighter.actionState = 16;
      }
      
      public function move(param1:Number = 0, param2:Number = 0) : void
      {
         if(param1 == 0 && param2 == 0)
         {
            this.stopMove();
            return;
         }
         if(Boolean(this._fighter.isInAir) && param1 != 0)
         {
            this._action.airMove = false;
         }
         param1 *= this._fighter.direct;
         this._fighter.setVelocity(param1,param2);
      }
      
      public function movePercent(param1:Number = 0, param2:Number = 0) : void
      {
         this.move(this._fighter.speed * param1,this._fighter.speed * param2);
      }
      
      public function stopMove() : void
      {
         this._fighter.setVelocity(0,0);
      }
      
      public function damping(param1:Number = 0, param2:Number = 0) : void
      {
         this._fighter.setDamping(param1,param2);
      }
      
      public function dampingPercent(param1:Number = 0, param2:Number = 0) : void
      {
         this._fighter.setDamping(this._fighter.speed * param1,this._fighter.speed * param2);
      }
      
      public function endAct() : void
      {
         this._action.clearAction();
         this._fighter.actionState = 40;
         this._moveTargetParam = null;
         this.setSteelBody(false);
      }
      
      public function fire(param1:String, param2:Object = null) : void
      {
         var mcName:String = null;
         var params:Object = null;
         mcName = param1;
         params = param2;
         var mc:MovieClip = this._mc.getChildByName(mcName) as MovieClip;
         if(Boolean(mc))
         {
            if(!params)
            {
               params = {};
            }
            params.mc = mc;
            params.hitVO = this._fighter.getCtrler().hitModel.getHitVOByDisplayName(mcName);
            FighterEventDispatcher.dispatchEvent(this._fighter,"FIRE_BULLET",params);
         }
         else
         {
            this._fighter.setAnimateFrameOut(function():void
            {
               fire(mcName,params);
            },1);
         }
      }
      
      public function addAttacker(param1:String, param2:Object = null) : void
      {
         var mcName:String = null;
         var params:Object = null;
         mcName = param1;
         params = param2;
         var mc:MovieClip = this._mc.getChildByName(mcName) as MovieClip;
         if(Boolean(mc))
         {
            if(!params)
            {
               params = {};
            }
            params.mc = mc;
            params.hitVO = this._fighter.getCtrler().hitModel.getHitVOByDisplayName(mcName);
            FighterEventDispatcher.dispatchEvent(this._fighter,"ADD_ATTACKER",params);
         }
         else
         {
            this._fighter.setAnimateFrameOut(function():void
            {
               addAttacker(mcName,params);
            },1);
         }
      }
      
      public function isApplyG(param1:Boolean) : void
      {
         this._fighter.isApplyG = param1;
      }
      
      public function gotoAndPlay(param1:String) : void
      {
         this._mc.goFrame(param1,true);
      }
      
      public function gotoAndStop(param1:String) : void
      {
         this._mc.goFrame(param1,false);
      }
      
      public function hurtFly(param1:Number, param2:Number) : void
      {
         this._mc.playHurtFly(param1 * this._fighter.direct,param2,false);
         this._action.isHurtFlying = true;
         this._fighter.actionState = 22;
         this._hurtDownFrame = 0;
         this._isFalling = false;
      }
      
      public function moveMC(param1:DisplayObject, param2:Object = null, param3:Object = null) : void
      {
         var _loc4_:IGameSprite = this._fighter.getCurrentTarget();
         if(Boolean(param2))
         {
            if(param2 is Number)
            {
               param1.x = this._fighter.x + param2;
            }
            else if(param2.target != undefined && Boolean(_loc4_))
            {
               param1.x = _loc4_.x - this._fighter.x;
               if(isNaN(Number(param2.target)))
               {
                  param1.x += Number(param2.target);
               }
            }
         }
         if(Boolean(param3))
         {
            if(param3 is Number)
            {
               param1.y = this._fighter.y + param3;
            }
            else if(param3.target != undefined && Boolean(_loc4_))
            {
               param1.y = _loc4_.y - this._fighter.y + Number(param3);
               if(isNaN(Number(param3.target)))
               {
                  param1.y += Number(param3.target);
               }
            }
         }
      }
      
      public function justHitToPlay(param1:String, param2:String, param3:Boolean = false, param4:Boolean = false) : void
      {
         if(this._fighter.getCtrler().justHit(param1,param4))
         {
            this._mc.goFrame(param2);
         }
         else if(param3)
         {
            this.idle();
         }
      }
      
      public function getAttacker(param1:String) : FighterAttackerCtrler
      {
         var _loc2_:FighterAttacker = GameCtrl.I.getAttacker(param1,this._fighter.team.id);
         if(Boolean(_loc2_))
         {
            return _loc2_.getCtrler();
         }
         return null;
      }
      
      public function moveTarget(param1:Object = null) : void
      {
         if(!param1)
         {
            if(Boolean(this._moveTargetParam))
            {
               this._moveTargetParam.clear();
               this._moveTargetParam = null;
            }
            return;
         }
         // 目标刚被击飞时结束过吸附：本次招式内不再接受新的吸引，避免角色包每帧重设把它又拽上天。
         if(this._moveTargetLocked)
         {
            return;
         }
         this._moveTargetParam = new MoveTargetParamVO(param1);
         this._moveTargetParam.setTarget(this._fighter.getCurrentTarget());
      }
      
      public function render() : void
      {
         if(this._ghostStepIng)
         {
            return;
         }
         // 换人时停期间完全不吃输入：只保留速度与位移（由 renderVelocity/fixGameSpritePosition 处理）
         if(this._tagFreezeIng)
         {
            return;
         }
         if(this._justDefenseFrame > 0)
         {
            --this._justDefenseFrame;
         }
         this._action.render();
         if(Boolean(this._moveTargetParam))
         {
            this.renderMoveTarget();
         }
         // 拼招赢家：窗口内每帧在输入轮询之前重放「全技能」动作槽（角色帧脚本每帧重写，必须重放）
         if(this._clashLinkFrame > 0)
         {
            this.setClashLinkAct(this._fighter.isInAir);
         }
         if(Boolean(this._actionCtrler))
         {
            this._actionCtrler.render();
         }
         // 换人模式(TAG)：这里只把请求入队，真正的增删由 TagModeCtrler 在
         // GameCtrl.render() 的 sprite 迭代之外执行（遍历中改 gameSprites 会漏/重渲染）。
         // 放在空中/地面分支之前，所以空中也能触发（空中换人走时停分支）。
         if(GameMode.isTagMode() && Boolean(this._actionCtrler) && Boolean(this._actionCtrler.enabled()) && Boolean(this._actionCtrler.tagSwitch()))
         {
            TagModeCtrler.requestSwitch(this._fighter);
         }
         if(this._action.isHurtFlying)
         {
            this.renderHurtFlying();
            return;
         }
         if(this._action.isHurting)
         {
            this.renderHurt();
            return;
         }
         // 拼招弹开窗口：只封输入，不接管动画/状态；窗口结束由 renderAnimate 收招。
         if(this._clashRecoilFrame > 0)
         {
            return;
         }
         if(this._action.isDefenseHiting)
         {
            this.renderDefense(false,true);
            return;
         }
         if(Boolean(this._action.hitTarget))
         {
            this.renderCheckTargetHit();
         }
         if(this.renderWanKaiCtrl())
         {
            return;
         }
         if(Boolean(this._fighter) && Boolean(this._fighter.isInAir) || Boolean(this._doingAirAction) && Boolean(!this._action.touchFloorBreakAct))
         {
            this.renderAirAction();
         }
         else
         {
            this.renderFloorAction();
         }
      }
      
      private function renderHurtFlying() : void
      {
         if(!this._fighter.isInAir)
         {
            this._isTouchFloor = true;
         }
         if(!this._fighter.isAlive)
         {
            return;
         }
         if(this._fighter.actionState == 24)
         {
            this._hurtDownFrame = 1;
         }
         if(this._hurtDownFrame > 0)
         {
            // 2026-10-21：_actionCtrler 判空（受击飞行期间同属 render() 链路，崩了会连带跳过 renderAnimate）
            if(++this._hurtDownFrame < 20)
            {
               if(Boolean(this._actionCtrler) && Boolean(this._actionCtrler.dashJump()))
               {
                  this.doHurtDownJump();
                  this._hurtDownFrame = 0;
               }
            }
         }
      }
      
      private function renderAssist() : void
      {
         // 换人模式(TAG)：召唤辅助被禁用（辅助键改成换人键），别让残留的 ADD_ASSISTER 链路触发
         if(GameMode.isTagMode())
         {
            return;
         }
         if(this._fighter.actionState != 0 && this._fighter.actionState != 20)
         {
            return;
         }
         if(this._actionCtrler.assist())
         {
            if(this._fighter.fzqi >= 100)
            {
               this._fighter.fzqi = 0;
               FighterEventDispatcher.dispatchEvent(this._fighter,"ADD_ASSISTER");
            }
         }
      }
      
      private function renderFloorAction() : void
      {
         if(!this._isTouchFloor)
         {
            this.touchFloor();
         }
         if(this._actionCtrler == null || !this._actionCtrler.enabled())
         {
            if(this._mc.currentFrameName == "走" || this._mc.currentFrameName == "防御")
            {
               this.idle();
            }
            return;
         }
         this.renderAssist();
         if(Boolean(this._action.catch1) && Boolean(this._actionCtrler.catch1()))
         {
            this.doCatch(this._action.catch1);
         }
         if(Boolean(this._action.catch2) && Boolean(this._actionCtrler.catch2()))
         {
            this.doCatch(this._action.catch2);
         }
         if(Boolean(this._action.bishaSUPER) && Boolean(this._actionCtrler.bishaSUPER()))
         {
            this.doBisha(this._action.bishaSUPER,this._action.bishaSUPERQi,true);
         }
         if(Boolean(this._action.bishaUP) && Boolean(this._actionCtrler.bishaUP()))
         {
            this.doBisha(this._action.bishaUP,this._action.bishaUPQi);
         }
         if(Boolean(this._action.bisha) && Boolean(this._actionCtrler.bisha()))
         {
            this.doBisha(this._action.bisha,this._action.bishaQi);
         }
         if(Boolean(this._action.skill2) && Boolean(this._actionCtrler.skill2()))
         {
            this.doSkill(this._action.skill2);
         }
         if(Boolean(this._action.skill1) && Boolean(this._actionCtrler.skill1()))
         {
            this.doSkill(this._action.skill1);
         }
         if(Boolean(this._action.zhao3) && Boolean(this._actionCtrler.zhao3()))
         {
            this.doSkill(this._action.zhao3);
         }
         if(Boolean(this._action.zhao2) && Boolean(this._actionCtrler.zhao2()))
         {
            this.doSkill(this._action.zhao2);
         }
         if(Boolean(this._action.attack) && Boolean(this._actionCtrler.attack()))
         {
            this.doAttack(this._action.attack);
         }
         if(Boolean(this._action.zhao1) && Boolean(this._actionCtrler.zhao1()))
         {
            this.doSkill(this._action.zhao1);
         }
         if(Boolean(this._action.defense) && Boolean(this._actionCtrler.defense()))
         {
            this.doDefense();
         }
         if(Boolean(this._action.dash) && Boolean(this._actionCtrler.dash()))
         {
            this.doDash(this._action.dash);
         }
         if(Boolean(this._action.moveLeft) && Boolean(this._actionCtrler.moveLEFT()))
         {
            this.doMove(this._action.moveLeft,-1);
         }
         if(Boolean(this._action.moveRight) && Boolean(this._actionCtrler.moveRIGHT()))
         {
            this.doMove(this._action.moveRight,1);
         }
         if(Boolean(this._action.jump) && Boolean(this._actionCtrler.jump()))
         {
            this.doJump(this._action.jump);
         }
         if(Boolean(this._action.jumpDown) && Boolean(this._actionCtrler.jumpDown()))
         {
            this.doJumpDown(this._action.jumpDown);
         }
         if(this._action.isMoving)
         {
            this.renderMoving();
         }
         if(this._action.isDefensing)
         {
            this.renderDefense();
         }
         if(FighterActionState.allowGhostStep(this._fighter.actionState))
         {
            if(this._actionCtrler.ghostStep())
            {
               this.doGhostStep();
            }
            if(this._actionCtrler.ghostJump())
            {
               this.doGhostJump();
            }
         }
         if(FighterActionState.isAttacking(this._fighter.actionState))
         {
            if(Boolean(this._action.attackAIR) && Boolean(this._actionCtrler.attackAIR()))
            {
               this.doAirAttack(this._action.attackAIR);
            }
            if(Boolean(this._action.skillAIR) && Boolean(this._actionCtrler.skillAIR()))
            {
               this.doAirSkill(this._action.skillAIR);
            }
            if(Boolean(this._action.bishaAIR) && Boolean(this._actionCtrler.bishaAIR()))
            {
               this.doAirBisha(this._action.bishaAIR,this._action.bishaAIRQi);
            }
         }
      }
      
      private function renderWanKaiCtrl() : Boolean
      {
         if(!this._actionCtrler || !this._actionCtrler.enabled())
         {
            return false;
         }
         if(this._actionCtrler.waiKai())
         {
            return this.checkDoWankai(this._action.waiKai,"万解");
         }
         if(this._actionCtrler.waiKaiW())
         {
            return this.checkDoWankai(this._action.waiKaiW,"万解W");
         }
         if(this._actionCtrler.waiKaiS())
         {
            return this.checkDoWankai(this._action.waiKaiS,"万解S");
         }
         return false;
      }
      
      private function checkDoWankai(param1:String, param2:String) : Boolean
      {
         if(Boolean(param1))
         {
            this.doWaiKaiAction(param1);
            return true;
         }
         if(this._doingAction == "砍1")
         {
            if(this._doActionFrame < 2)
            {
               this.doWaiKaiAction(param2);
               return true;
            }
         }
         return false;
      }
      
      public function renderAnimate() : void
      {
         if(this._justHurtResume)
         {
            this._fighter.isAllowBeHit = true;
            this._justHurtResume = false;
         }
         this.renderBeHitGap();
         if(GameConfig.DIAG_CLASH_STUCK)
         {
            this.renderStuckDiag();
         }
         if(this._clashLinkFrame > 0)
         {
            --this._clashLinkFrame;
         }
         // 拼招弹开窗口：归零时强制收招，避免动作/状态悬空（2026-11-29）
         if(this._clashRecoilFrame > 0)
         {
            --this._clashRecoilFrame;
            if(this._clashRecoilFrame == 0 && !this._action.isHurting && Boolean(this._fighter.isAlive))
            {
               this.idle();
            }
         }
         if(Boolean(this._mc))
         {
            this._mc.renderAnimate();
         }
         if(Boolean(this._actionCtrler))
         {
            this._actionCtrler.renderAnimate();
         }
         if(this._ghostStepIng)
         {
            this.renderGhostStep();
            return;
         }
         if(Boolean(this._action))
         {
            if(this._action.isHurting)
            {
               this.renderHurtAnimate();
            }
            if(this._action.isDefenseHiting)
            {
               this.renderDefensHiting();
            }
            if(this._action.isJumping)
            {
               this.renderJumpAnimate();
            }
            if(Boolean(this._doingAction))
            {
               ++this._doActionFrame;
            }
            if(this._action.isDefensing)
            {
               this.renderDefenseAnimate();
            }
         }
         if(Boolean(this._mc) && this._mc.currentFrameName == "站立")
         {
            if(++this._autoDirectFrame > 5)
            {
               this._fighter.getCtrler().setDirectToTarget();
               this._autoDirectFrame = 0;
            }
         }
      }
      
      private function renderAirAction() : void
      {
         if(!this._action.isJumping)
         {
            this.fall();
         }
         this._isTouchFloor = false;
         if(this._actionCtrler == null || !this._actionCtrler.enabled())
         {
            return;
         }
         if(Boolean(this._action.attackAIR) && Boolean(this._actionCtrler.attackAIR()))
         {
            this.doAirAttack(this._action.attackAIR);
         }
         if(Boolean(this._action.skillAIR) && Boolean(this._actionCtrler.skillAIR()))
         {
            this.doAirSkill(this._action.skillAIR);
         }
         if(Boolean(this._action.bishaAIR) && Boolean(this._actionCtrler.bishaAIR()))
         {
            this.doAirBisha(this._action.bishaAIR,this._action.bishaAIRQi);
         }
         if(Boolean(this._action.jump) && Boolean(this._actionCtrler.jump()))
         {
            this.doAirJump(this._action.jump);
         }
         if(Boolean(this._action.jumpQuick) && Boolean(this._actionCtrler.jumpQuick()))
         {
            this.doAirJump(this._action.jumpQuick);
         }
         if(FighterActionState.isAttacking(this._fighter.actionState))
         {
            if(Boolean(this._action.bishaSUPER) && Boolean(this._actionCtrler.bishaSUPER()))
            {
               this.doBisha(this._action.bishaSUPER,this._action.bishaSUPERQi,true);
            }
            if(Boolean(this._action.bishaUP) && Boolean(this._actionCtrler.bishaUP()))
            {
               this.doBisha(this._action.bishaUP,this._action.bishaUPQi);
            }
            if(Boolean(this._action.bisha) && Boolean(this._actionCtrler.bisha()))
            {
               this.doBisha(this._action.bisha,this._action.bishaQi);
            }
            if(Boolean(this._action.skill2) && Boolean(this._actionCtrler.skill2()))
            {
               this.doSkill(this._action.skill2);
            }
            if(Boolean(this._action.skill1) && Boolean(this._actionCtrler.skill1()))
            {
               this.doSkill(this._action.skill1);
            }
            if(Boolean(this._action.zhao3) && Boolean(this._actionCtrler.zhao3()))
            {
               this.doSkill(this._action.zhao3);
            }
            if(Boolean(this._action.zhao2) && Boolean(this._actionCtrler.zhao2()))
            {
               this.doSkill(this._action.zhao2);
            }
            if(Boolean(this._action.attack) && Boolean(this._actionCtrler.attack()))
            {
               this.doAttack(this._action.attack);
            }
            if(Boolean(this._action.zhao1) && Boolean(this._actionCtrler.zhao1()))
            {
               this.doSkill(this._action.zhao1);
            }
         }
         if(Boolean(this._action.dash) && Boolean(this._actionCtrler.dash()))
         {
            this.doDashAir(this._action.dash);
         }
         if(this._action.airMove)
         {
            this.doAirMove();
         }
         if(this._actionCtrler.ghostJump())
         {
            this.doGhostJump();
         }
         if(this._actionCtrler.ghostJumpDown())
         {
            this.doGhostJumpDown();
         }
      }
      
      private function renderMoveTarget() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         var _loc3_:DisplayObject = null;
         var _loc4_:IGameSprite = this._moveTargetParam.target;
         if(!_loc4_)
         {
            return;
         }
         // 2026-11-27 修「吸附+击倒=起飞」：目标一旦进入击飞/倒地/死亡，立刻结束吸引并恢复重力。
         // 否则每帧的 setVecY(-speed.y) / 直接改 y 会把击倒速度顶掉，isInAir 永远为真，角色一路往上飞。
         if(_loc4_ is FighterMain)
         {
            var _loc5_:int = (_loc4_ as FighterMain).actionState;
            if(_loc5_ == FighterActionState.HURT_FLYING || _loc5_ == FighterActionState.HURT_DOWN || _loc5_ == FighterActionState.HURT_DOWN_TAN || _loc5_ == FighterActionState.DEAD)
            {
               this._moveTargetLocked = true;
               this.moveTarget(null);
               return;
            }
         }
         if(Boolean(this._moveTargetParam.followMcName))
         {
            _loc3_ = this._mc.getChildByName(this._moveTargetParam.followMcName);
            if(!_loc3_)
            {
               return;
            }
            _loc1_ = this._fighter.x + _loc3_.x * this._fighter.direct;
            _loc2_ = this._fighter.y + _loc3_.y;
         }
         else
         {
            if(!isNaN(this._moveTargetParam.x))
            {
               _loc1_ = Number(this._moveTargetParam.x);
            }
            if(!isNaN(this._moveTargetParam.y))
            {
               _loc2_ = Number(this._moveTargetParam.y);
            }
         }
         if(Boolean(this._moveTargetParam.speed))
         {
            if(this._moveTargetParam.speed.x > 0 && !isNaN(_loc1_))
            {
               if(_loc4_.x > _loc1_ + this._moveTargetParam.speed.x)
               {
                  _loc4_.x -= this._moveTargetParam.speed.x;
               }
               if(_loc4_.x < _loc1_ - this._moveTargetParam.speed.x)
               {
                  _loc4_.x += this._moveTargetParam.speed.x;
               }
               if(_loc4_.y > _loc2_ + this._moveTargetParam.speed.y)
               {
                  if(_loc4_ is BaseGameSprite)
                  {
                     (_loc4_ as BaseGameSprite).setVecY(-this._moveTargetParam.speed.y);
                     (_loc4_ as BaseGameSprite).setDampingY(1);
                  }
                  else
                  {
                     _loc4_.y -= this._moveTargetParam.speed.y;
                  }
               }
               if(_loc4_.y < _loc2_ - this._moveTargetParam.speed.y)
               {
                  if(_loc4_ is BaseGameSprite)
                  {
                     (_loc4_ as BaseGameSprite).setVecY(this._moveTargetParam.speed.y);
                     (_loc4_ as BaseGameSprite).setDampingY(1);
                  }
                  else
                  {
                     _loc4_.y += this._moveTargetParam.speed.y;
                  }
               }
            }
         }
         else
         {
            if(!isNaN(_loc1_))
            {
               _loc4_.x = _loc1_;
            }
            if(!isNaN(_loc2_))
            {
               _loc4_.y = _loc2_;
            }
         }
      }
      
      private function fall() : void
      {
         if(this._isFalling)
         {
            return;
         }
         if(Boolean(this._doingAction))
         {
            return;
         }
         this._action.clearState();
         this._action.clearAction();
         this.setAirAllAct();
         this.setJump();
         this._isFalling = true;
         this._doingAirAction = null;
         this._isTouchFloor = false;
         this._isDefense = false;
         this._fighter.setVecX(0);
         this.setTouchFloor("落地",true);
         this._mc.goFrame("落",false);
      }
      
      public function touchFloor() : void
      {
         if(!this._fighter.isAlive)
         {
            return;
         }
         var _loc1_:String = this._action.touchFloor;
         if(this._isFalling)
         {
            if(!_loc1_)
            {
               _loc1_ = "落地";
            }
         }
         if(_loc1_ == null)
         {
            return;
         }
         var _loc2_:Object = _loc1_ == "落地" ? {
            "call":this.setAttack,
            "delay":1
         } : null;
         this.doAction(_loc1_,false,_loc2_);
         this.effectCtrler.touchFloor();
         this._action.airHitTimes = this._fighter.airHitTimes;
         this._action.jumpTimes = this._fighter.jumpTimes;
         this._isTouchFloor = true;
         this._isFalling = false;
      }
      
      private function doAction(param1:String, param2:Boolean = false, param3:Object = null) : void
      {
         if(param1 == null)
         {
            return;
         }
         this.effectCtrler.endShadow();
         this.effectCtrler.endShake();
         this._fighter.setVelocity(0,0);
         this._action.isMoving = false;
         this._action.isDefensing = false;
         this._action.isDashing = false;
         this._doingAction = param1;
         this._doingAirAction = param2 ? param1 : null;
         this._action.clearAction();
         this._isFalling = false;
         this._isDefense = false;
         this._fighter.isAllowBeHit = true;
         this._fighter.isCross = false;
         this._fighter.isApplyG = true;
          this._doActionFrame = 0;
          this._actionStartFrame = GameCtrl.I.renderFrame;
          this._clashLinkFrame = 0;
          this._moveTargetLocked = false;
          ++this.doActionTimes;
          this._mc.goFrame(param1,true,0,param3);
          this._fighter.dispatchEvent(new FighterEvent("DO_ACTION"));
      }
      
      private function setMoveAction() : void
      {
         this._action.clearAction();
         this._action.isMoving = true;
         this.setMove();
         this.setAttack();
         this.setZhao1();
         this.setZhao3();
         this.setSkill2();
         this.setJump();
         this.setDash();
         this.setBisha();
         this.setBishaUP();
         this.setDefense();
         this.setCatch1();
         this.setCatch2();
      }
      
      private function renderMoving() : void
      {
         if(this._actionCtrler.moveLEFT())
         {
            this._fighter.direct = -1;
            this.move(this._fighter.speed);
         }
         else if(this._actionCtrler.moveRIGHT())
         {
            this._fighter.direct = 1;
            this.move(this._fighter.speed);
         }
         else
         {
            this.idle();
         }
      }
      
      private function doMove(param1:String, param2:int = 1) : void
      {
         if(this._action.isMoving)
         {
            return;
         }
         this._mc.goFrame(param1,true);
         this._fighter.actionState = 0;
         this.setMoveAction();
      }
      
      private function doAirMove() : void
      {
         if(this._actionCtrler.moveLEFT())
         {
            this._fighter.move(-this._fighter.speed);
         }
         if(this._actionCtrler.moveRIGHT())
         {
            this._fighter.move(this._fighter.speed);
         }
      }
      
      private function renderDefense(param1:Boolean = true, param2:Boolean = false) : void
      {
         if(this._actionCtrler.moveLEFT())
         {
            if(this._fighter.direct != -1)
            {
               this._fighter.direct = -1;
               this.setDefenseAction(param1,param2);
            }
         }
         if(this._actionCtrler.moveRIGHT())
         {
            if(this._fighter.direct != 1)
            {
               this._fighter.direct = 1;
               this.setDefenseAction(param1,param2);
            }
         }
      }
      
      private function renderDefenseAnimate() : void
      {
         if(this._action.isDefenseHiting)
         {
            return;
         }
         if(this._defenseFrameDelay-- > 0)
         {
            return;
         }
         if(Boolean(this._actionCtrler.enabled()) && Boolean(this._actionCtrler.defense()))
         {
            if(!this._isDefense)
            {
               this._isDefense = true;
            }
         }
         else
         {
            if(this._defenseFrameDelay > -5)
            {
               return;
            }
            this._action.isDefensing = false;
            this._mc.goFrame("防御恢复",false,0,{
               "call":this.idle,
               "delay":1
            });
         }
      }
      
      private function setDefenseAction(param1:Boolean = true, param2:Boolean = false) : void
      {
         if(param1)
         {
            this._action.clearAction();
            this._action.clearState();
            this._action.isDefensing = true;
            this.setSkill1();
            this.setZhao2();
            this.setBishaSUPER();
            this.setJumpDown();
         }
         if(param2)
         {
            this._isDefense = true;
         }
         else
         {
            this._isDefense = this._justDefenseFrame > 0 ? true : false;
         }
         this._defenseFrameDelay = 1;
         this._mc.goFrame("防御",true,3);
      }
      
      private function doDefense() : void
      {
         if(this._action.isDefensing)
         {
            return;
         }
         this._fighter.actionState = 20;
         this.dampingPercent(1,1);
         this.setDefenseAction();
      }
      
      private function doDash(param1:String) : void
      {
         if(!this._fighter.hasEnergy(20,true))
         {
            return;
         }
         this._fighter.useEnergy(20);
         if(this._actionCtrler.moveLEFT())
         {
            this._fighter.direct = -1;
         }
         if(this._actionCtrler.moveRIGHT())
         {
            this._fighter.direct = 1;
         }
         this.doAction(param1);
         this._fighter.actionState = 15;
         this._fighter.isAllowBeHit = false;
         this.isApplyG(false);
      }
      
      private function doDashAir(param1:String) : void
      {
         if(this._action.jumpTimes < 1)
         {
            return;
         }
         if(!this._fighter.hasEnergy(30,true))
         {
            return;
         }
         this._fighter.useEnergy(30);
         this.doAction(param1);
         this._fighter.actionState = 15;
         this._fighter.isAllowBeHit = false;
         this.isApplyG(false);
         this._action.jumpTimes = 0;
      }
      
      private function doJump(param1:String) : void
      {
         if(this._action.jumpTimes <= 0)
         {
            return;
         }
         this._action.clearAction();
         this._action.clearState();
         this._doingAction = null;
         this._doingAirAction = null;
         this._mc.goFrame("起跳",false);
         this._jumpDelayFrame = 2;
         this._action.isJumping = true;
         this._fighter.actionState = 14;
      }
      
      private function doJumpDown(param1:String) : void
      {
         if(this._fighter.isTouchBottom)
         {
            return;
         }
         this._action.clear();
         this._action.jumpTimes = 0;
         this._fighter.setVecY(5);
         this._fighter.setDamping(0,1);
         this._fighter.y += 1;
         this._isDefense = false;
         this._mc.goFrame(param1,false);
         this.setTouchFloor();
      }
      
      private function doAirJump(param1:String) : void
      {
         if(this._action.jumpTimes <= 0)
         {
            return;
         }
         this._action.clearAction();
         this._action.clearState();
         this._doingAction = null;
         this._doingAirAction = null;
         this._jumpDelayFrame = 1;
         this._action.isJumping = true;
         this._fighter.actionState = 14;
      }
      
      public function renderJumpAnimate() : void
      {
         if(Boolean(this._doingAction))
         {
            return;
         }
         if(this._jumpDelayFrame > 0)
         {
            --this._jumpDelayFrame;
            if(this._jumpDelayFrame == 0)
            {
               this._isFalling = false;
               --this._action.jumpTimes;
               this._mc.goFrame("跳",false);
               this._fighter.jump();
               this.setAirAllAct();
               if(this._fighter.isInAir)
               {
                  this.effectCtrler.jumpAir();
               }
               else
               {
                  this.effectCtrler.jump();
               }
            }
            return;
         }
         if(this._mc.getCurrentFrameCount() == 2)
         {
            this.setJumpQuick();
         }
         var _loc1_:Number = Number(this._fighter.getVecY());
         if(this._mc.currentFrameName != "跳中" && _loc1_ > -this._fighter.jumpPower * 0.35)
         {
            this._mc.goFrame("跳中",false);
            this._fighter.setAnimateFrameOut(this.setJump,5);
         }
         if(_loc1_ >= 0)
         {
            this._action.isJumping = false;
            this._isFalling = true;
         }
      }
      
      private function doAttack(param1:String) : void
      {
         this.doAction(param1);
         this._fighter.actionState = 10;
      }
      
      private function doSkill(param1:String) : void
      {
         this.doAction(param1);
         this._fighter.actionState = 11;
      }
      
      private function doCatch(param1:String) : void
      {
         if(!this.allowCatch())
         {
            return;
         }
         this.doAction(param1);
         this._fighter.actionState = 11;
      }
      
      private function doBisha(param1:String, param2:int, param3:Boolean = false) : void
      {
         if(GameConfig.INFINITE_ENERGY)
         {
            param2 = 0;
         }
         if(!this._fighter.useQi(param2))
         {
            return;
         }
         this._fighter.actionState = param3 ? 13 : 12;
         this.doAction(param1);
      }
      
      private function doWaiKaiAction(param1:String) : void
      {
         // 2026-09-09 竞技规则移植：允许变身关闭时拦截变身动作
         if(!GameData.I.config.allowWankai)
         {
            return;
         }
         if(!this._mc.checkFrame(param1))
         {
            return;
         }
         if(!GameConfig.INFINITE_ENERGY)
         {
         }
         if(!this._fighter.useQi(300))
         {
            return;
         }
         this._fighter.actionState = 50;
         this.doAction(param1);
         this._fighter.isAllowBeHit = false;
      }
      
      private function doAirAttack(param1:String) : void
      {
         if(this._doingAction == null && this._action.airHitTimes <= 0)
         {
            return;
         }
         this._fighter.addDamping(0,3);
         --this._action.airHitTimes;
         this._action.jumpTimes = 0;
         this.doAction(param1,true);
         this._fighter.actionState = 10;
      }
      
      private function doAirSkill(param1:String) : void
      {
         if(this._doingAction == null && this._action.airHitTimes <= 0)
         {
            return;
         }
         this._action.airHitTimes = 0;
         this._action.jumpTimes = 0;
         this.doAction(param1,true);
         this._fighter.actionState = 11;
      }
      
      private function doAirBisha(param1:String, param2:int) : void
      {
         if(this._doingAction == null && this._action.airHitTimes <= 0)
         {
            return;
         }
         if(!this._fighter.useQi(param2))
         {
            return;
         }
         this._fighter.actionState = 12;
         this._action.airHitTimes = 0;
         this.doAction(param1,true);
      }
      
      public function beHit(param1:HitVO, param2:Rectangle = null) : void
      {
         var _loc3_:BaseGameSprite = null;
         var _loc4_:Number = NaN;
         var _loc5_:Number = NaN;
         if(Boolean(this._action.hurtAction))
         {
            this.doAction(this._action.hurtAction);
            return;
         }
         if(this._fighter.getIsTouchSide())
         {
            if(Boolean(param1.owner) && param1.owner is BaseGameSprite)
            {
               _loc3_ = param1.owner as BaseGameSprite;
               if(Math.abs(this._fighter.x - param1.owner.x) < 100)
               {
                  _loc4_ = 0.3;
                  _loc5_ = -param1.hitx * _loc3_.direct * 1.4;
                  if(_loc5_ > 20)
                  {
                     _loc5_ = 20;
                  }
                  if(_loc5_ < -20)
                  {
                     _loc5_ = -20;
                  }
                  _loc3_.setVec2(_loc5_,0,_loc4_,0);
               }
            }
         }
         if(this._isDefense)
         {
            if(param1.isBreakDef && param1.hitType == 11)
            {
               this.doHurt(param1,param2);
               return;
            }
            if(param1.checkDirect && Boolean(param1.owner))
            {
               if(this.checkDefDirect(param1.owner))
               {
                  this.doHurt(param1,param2);
                  return;
               }
            }
            this.doDefenseHit(param1,param2);
         }
         else if(Boolean(this._fighter.isSteelBody) && Boolean(this._fighter.isAlive))
         {
            this.doSteelHurt(param1,param2);
         }
         else
         {
            this.doHurt(param1,param2);
         }
      }
      
      private function checkDefDirect(param1:IGameSprite) : Boolean
      {
         var _loc2_:int = 5;
         if(this._fighter.x < param1.x - _loc2_)
         {
            return this._fighter.direct < 0 && param1.direct < 0;
         }
         if(this._fighter.x > param1.x + _loc2_)
         {
            return this._fighter.direct > 0 && param1.direct > 0;
         }
         return false;
      }
      
      private function doSteelHurt(param1:HitVO, param2:Rectangle) : void
      {
         var _loc3_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc5_:* = NaN;
         var _loc6_:* = NaN;
         if(!this._fighter.isSuperSteelBody && (Boolean(this._fighter.energyOverLoad) || param1.isBisha() || param1.isCatch()))
         {
            this.doHurt(param1,param2);
            return;
         }
         this._fighter.hurtHit = param1;
         if(this._fighter.isSuperSteelBody)
         {
            this._fighter.loseHp(param1.getDamage() * 0.3);
         }
         else
         {
            this._fighter.loseHp(param1.getDamage() * 0.65);
         }
         if(Boolean(this._fighter.isAlive) && Boolean(GameLogic.checkFighterDie(this._fighter)))
         {
            FighterEventDispatcher.dispatchEvent(this._fighter,"DIE");
            this._fighter.isAlive = false;
            this.doHurt(param1,param2);
            return;
         }
         if(param1.hurtType == 1)
         {
            this._beHitGap = 10;
         }
         else
         {
            this._beHitGap = 4;
         }
         if(this._fighter.isSuperSteelBody)
         {
            this._fighter.useEnergy(param1.getDamage() * 0.2);
         }
         else if(param1.isBreakDef)
         {
            this._fighter.useEnergy(param1.getDamage());
         }
         else
         {
            this._fighter.useEnergy(param1.getDamage() * 0.4);
         }
         this._fighter.isAllowBeHit = false;
         if(!this._fighter.isSuperSteelBody)
         {
            _loc3_ = param1.hitx;
            _loc4_ = param1.hity;
            if(Boolean(param1.owner))
            {
               _loc3_ *= param1.owner.direct;
            }
            _loc5_ = _loc3_;
            _loc6_ = _loc4_;
            if(param1.isBreakDef)
            {
               _loc5_ *= 2;
               _loc6_ *= 2;
            }
            this._fighter.setVec2(_loc5_,_loc6_,Math.abs(_loc3_ * 0.1),Math.abs(_loc4_ * 0.1));
         }
         if(Boolean(param1) && Boolean(param2))
         {
            EffectCtrl.I.doSteelHitEffect(param1,param2,this._fighter);
         }
      }
      
      private function doHurt(param1:HitVO, param2:Rectangle) : void
      {
         try { Debugger.log("【受击进入】id=" + this._fighter.id + " hurtType=" + param1.hurtType + " hurtTime=" + param1.hurtTime + " actionState=" + this._fighter.actionState + " _hurtHoldFrame=" + this._hurtHoldFrame); } catch (e:Error) {}
         // 2026-09-09 竞技规则移植：防重复连判定（重复命中无伤害、走受击飞行）
         this._hasBadAction = this.hurtActionCheck(param1);
         this.effectCtrler.endShadow();
         this.effectCtrler.endShake();
         this._fighter.hurtHit = param1;
         if(!this._hasBadAction)
         {
            this._fighter.loseHp(param1.getDamage());
         }
         if(Boolean(this._fighter.isAlive) && Boolean(GameLogic.checkFighterDie(this._fighter)))
         {
            FighterEventDispatcher.dispatchEvent(this._fighter,"DIE");
            this._fighter.isAlive = false;
         }
         this._beHitGap = 4;
         this._fighter.isAllowBeHit = false;
         this._fighter.isApplyG = true;
         this._isDefense = false;
         var _loc3_:Number = param1.hitx;
         var _loc4_:Number = param1.hity;
         if(Boolean(param1.owner))
         {
            _loc3_ *= param1.owner.direct;
         }
         if(this._fighter.isInAir)
         {
            if(_loc4_ <= 0)
            {
               _loc4_ -= 3;
            }
         }
         else if(_loc4_ < 0)
         {
            _loc4_ -= 6;
            this._isTouchFloor = false;
         }
         this._action.clearState();
         this._doingAirAction = null;
         this._doingAction = null;
         this.setSteelBody(false);
         if(param1.hurtType == 0 && !this._hasBadAction)
         {
            this._action.isHurting = true;
            this._hurtHoldFrame = Math.round(param1.hurtTime / 1000 * 30) + GameConfig.HURT_FRAME_OFFSET;
            if(this._hurtHoldFrame < 4)
            {
               this._hurtHoldFrame = 4;
            }
            if(param1.hitType == 11)
            {
               this._mc.goFrame("被打",false);
            }
            else
            {
               this._mc.goFrame("被打",true,7);
            }
            this._fighter.actionState = 21;
            this._fighter.setVelocity(_loc3_,_loc4_);
            this._fighter.setDamping(0.1,0.5);
            if(Boolean(this._fighter.isAlive) && Boolean(HitType.isHeavy(param1.hitType)))
            {
               this._fighter.getCtrler().getVoiceCtrl().playVoice(0,0.5);
            }
         }
         if(param1.hurtType == 1 || this._hasBadAction)
         {
            this._action.isHurtFlying = true;
            this._fighter.actionState = 22;
            this._hurtDownFrame = 0;
            if(this._hasBadAction)
            {
               this._mc.playHurtFly(_loc3_,_loc4_ > 0 ? 0 : _loc4_);
            }
            else
            {
               this._mc.playHurtFly(_loc3_,_loc4_);
            }
            if(this._fighter.isAlive)
            {
               this._fighter.getCtrler().getVoiceCtrl().playVoice(1,1);
            }
            else
            {
               this._fighter.getCtrler().getVoiceCtrl().playVoice(2,1);
            }
            this.hurtActionClear();
         }
         if(Boolean(param1) && Boolean(param2))
         {
            EffectCtrl.I.doHitEffect(param1,param2,this._fighter);
         }
         this._isFalling = false;
      }
      
      // 2026-09-09 竞技规则移植：以下三方法照 fork 3.3竞技项 移植（重复连判定链）
      private function hurtActionCheck(param1:HitVO) : Boolean
      {
         var target:* = param1.owner;
         if(!target)
         {
            return false;
         }
         if(!this.beHitActions)
         {
            this.beHitActions = new Object();
         }
         if(target is FighterMain || target is Bullet || target is FighterAttacker)
         {
            var targetAction:* = target.getDoingAction();
            if(!targetAction || !targetAction.action)
            {
               return false;
            }
            if(this.hurtActionRepeatCheck(targetAction))
            {
               return true;
            }
            this._lastHurtActionTimes = targetAction.times;
         }
         return false;
      }
      
      private function hurtActionRepeatCheck(param1:Object) : Boolean
      {
         if(GameData.I.config.isAllowRepeatAttack)
         {
            return false;
         }
         if(!this.beHitActions[param1.action])
         {
            this.beHitActions[param1.action] = param1.times;
            return false;
         }
         if(this.beHitActions[param1.action] != param1.times)
         {
            return true;
         }
         return false;
      }
      
      private function hurtActionClear() : void
      {
         this._hasBadAction = false;
         this.beHitActions = null;
         this._lastHurtActionTimes = 0;
      }
       
       private function renderHurt() : void
      {
         if(!this._fighter.isAlive)
         {
            return;
         }
         // 2026-10-21：逐帧日志改为 DIAG_HURT 开关控制（默认关）。Debugger.log 每次都会同步 flush 写 flash，
         // 受击期每帧一条在手机上足以明显掉帧，反过来放大所有暂停窗口的重叠概率。
         if(Debugger.DIAG_HURT)
         {
            try { Debugger.log("【渲染层受击】id=" + this._fighter.id + " _hurtHoldFrame=" + this._hurtHoldFrame + " explodeSteelFrame=" + this._fighter.explodeSteelFrame + " isHurting=" + this._action.isHurting + " _hurtStuckFrame=" + this._hurtStuckFrame); } catch (e:Error) {}
         }
         this.renderHurtBreak();
         // 【安全网1】_hurtHoldFrame 异常（NaN/极值）—— 立即强制恢复
         if(isNaN(this._hurtHoldFrame) || this._hurtHoldFrame < -100 || this._hurtHoldFrame > 9999)
         {
            try { Debugger.log("【安全网1】_hurtHoldFrame 异常值=" + this._hurtHoldFrame); } catch (e:Error) {}
            this.hurtResume();
            return;
         }
         // 兜底：若僵直帧已归零但 renderAnimate 的恢复分支因渲染链路中断未执行（如 _ghostStepIng 短路、空指针异常），强制恢复，避免永卡
         // 2026-10-21 卡死修复：门控从 explodeSteelFrame 改为 explodeHitFrame。
         // 原写法用「钢体窗口」(_explodeSteelFrame=60) 当门，而它的唯一递减点就在 renderAnimate() 里——
         // 渲染链路一断，计数器永久 >0，两道安全网就跟着一起失效（自锁，这就是上一轮修复没生效的原因）。
         // 真正需要避让的只有灵爆的 10 帧命中判定窗口；钢体窗口期间必须允许退出受击态，两者是独立的。
         if(this._hurtHoldFrame <= 0 && this._fighter.explodeHitFrame <= 0)
         {
            if(this._fighter.isAlive)
            {
               this.hurtResume();
            }
            else
            {
               this._action.clearState();
               if(this._fighter.isInAir)
               {
                  var _loc1_:Point = this._fighter.getVec2();
                  this.hurtFly(_loc1_.x,_loc1_.y);
               }
               else
               {
                  this._mc.playHurtDown();
               }
            }
         }
         else
         {
            // 【安全网2】isHurting 卡住超过 150 帧（5 秒@30fps）且灵爆命中窗口已过 → 强制恢复
            // 正常递减时 _hurtStuckFrame 会被 hurtResume 清零或自然累积到下一帧——这里只在异常时累加
            if(this._action.isHurting && this._fighter.explodeHitFrame <= 0)
            {
               this._hurtStuckFrame++;
               if(this._hurtStuckFrame > 150)
               {
                  try { Debugger.log("【安全网2】isHurting 卡住 150 帧, 强制恢复 id=" + this._fighter.id + " _hurtHoldFrame=" + this._hurtHoldFrame + " steel=" + this._fighter.explodeSteelFrame); } catch (e:Error) {}
                  this.hurtResume();
               }
            }
            else
            {
               this._hurtStuckFrame = 0;
            }
         }
      }
      
      private function renderHurtBreak() : void
      {
         // 2026-10-21 卡死修复：_actionCtrler 判空（与 renderFloorAction:783 的写法对齐）。
         // 这是整条 render() 链上唯一「无条件执行且不判空」的解引用：一旦为 null 就每帧 #1009，
         // 被 GameMainLogicCtrler.renderGameSprite 的 try 吞掉，连带跳过同帧 renderAnimate()，
         // 三个计时器（_hurtHoldFrame / _explodeSteelFrame / _explodeHitFrame）同时停摆。
         if(Debugger.DIAG_HURT)
         {
            try { Debugger.log("【灵压爆发检查】id=" + this._fighter.id + " specailSkill=" + (Boolean(this._actionCtrler) ? this._actionCtrler.specailSkill() : "NO_CTRLER") + " energy=" + this._fighter.energy + " qi=" + this._fighter.qi); } catch (e:Error) {}
         }
         if(!this._actionCtrler || !this._actionCtrler.specailSkill())
         {
            return;
         }
         if(!this._fighter.hasEnergy(50))
         {
            return;
         }
         if(this._fighter.qi < 100)
         {
            return;
         }
         var _loc1_:HitVO = this._fighter.getLastHurtHitVO();
         var _loc5_:Boolean = Boolean(_loc1_) && _loc1_.isBisha();
         if(_loc5_)
         {
            return;
         }
         var _loc2_:Boolean = Boolean(this._fighter.hurtBreakHit());
         if(_loc2_)
         {
            return;
         }
         var _loc3_:int = int(this._fighter.currentHurtDamage());
         if(_loc3_ > 210)
         {
            return;
         }
         this._fighter.useQi(100);
         this._fighter.useEnergy(100);
         if(this._fighter.data.comicType == 1)
         {
            this._fighter.replaceSkill();
         }
         else
         {
            this._fighter.energyExplode();
         }
         FighterEventDispatcher.dispatchEvent(this._fighter,"HURT_RESUME");
      }
      
      private function renderHurtAnimate() : void
      {
         var _loc1_:Point = null;
         if(Debugger.DIAG_HURT)
         {
            try { Debugger.log("【僵直递减】id=" + this._fighter.id + " _hurtHoldFrame(递减前)=" + (this._hurtHoldFrame + 1)); } catch (e:Error) {}
         }
         if(this._hurtHoldFrame-- <= 0)
         {
            try { Debugger.log("【僵直归零】id=" + this._fighter.id + " isAlive=" + this._fighter.isAlive); } catch (e:Error) {}
            if(!this._fighter.isAlive)
            {
               this._action.clearState();
               if(this._fighter.isInAir)
               {
                  _loc1_ = this._fighter.getVec2();
                  this.hurtFly(_loc1_.x,_loc1_.y);
               }
               else
               {
                  this._mc.playHurtDown();
               }
               this._fighter.getCtrler().getVoiceCtrl().playVoice(2,1);
            }
            else
            {
               this.hurtResume();
            }
         }
      }
      
      // 2026-10-21：改为 public —— FighterMC 的起身兜底需要主动收状态（见 FighterMC.renderHurtFly case 4）
      public function hurtResume() : void
      {
         try { Debugger.log("【僵直恢复】id=" + this._fighter.id + " isInAir=" + this._fighter.isInAir + " _isTouchFloor=" + this._isTouchFloor + " _hurtStuckFrame=" + this._hurtStuckFrame); } catch (e:Error) {}
         this._hurtStuckFrame = 0;
         if(!this._fighter.isInAir && !this._isTouchFloor)
         {
            this._isTouchFloor = true;
         }
         this.idle();
         FighterEventDispatcher.dispatchEvent(this._fighter,"HURT_RESUME");
      }
      
      private function renderBeHitGap() : void
      {
         if(this._beHitGap > 0)
         {
            if(--this._beHitGap <= 0)
            {
               this._fighter.isAllowBeHit = true;
            }
         }
      }
      
      private function doDefenseHit(param1:HitVO, param2:Rectangle) : void
      {
         this._fighter.loseHp(param1.getDamage() * 0.05);
         if(Boolean(this._fighter.isAlive) && Boolean(GameLogic.checkFighterDie(this._fighter)))
         {
            FighterEventDispatcher.dispatchEvent(this._fighter,"DIE");
            this._fighter.isAlive = false;
            this.doHurt(param1,param2);
            return;
         }
         this._fighter.defenseHit = param1;
         var _loc3_:int = 0;
         if(param1.isBreakDef)
         {
            _loc3_ = 90;
         }
         else
         {
            _loc3_ = param1.getDamage() / 5;
            if(_loc3_ > 50)
            {
               _loc3_ = 50;
            }
         }
         if(!this._fighter.hasEnergy(_loc3_,false))
         {
            this._fighter.useEnergy(_loc3_);
            this.doBreakDefense(param1,param2);
            return;
         }
         this._fighter.useEnergy(_loc3_);
         this._beHitGap = 4;
         this._fighter.isAllowBeHit = false;
         var _loc4_:Number = param1.hitx;
         if(Boolean(param1.owner))
         {
            _loc4_ *= param1.owner.direct;
         }
         this._action.isDefenseHiting = true;
         if(param1.hurtType == 0)
         {
            this._defenseHoldFrame = param1.hurtTime / 1000 * GameConfig.FPS_GAME / 5;
            if(this._defenseHoldFrame < 5)
            {
               this._defenseHoldFrame = 5;
            }
            if(this._defenseHoldFrame > 10)
            {
               this._defenseHoldFrame = 10;
            }
         }
         else
         {
            this._defenseHoldFrame = 10;
            this._beHitGap = 8;
         }
         this._fighter.setVelocity(_loc4_,0);
         this._fighter.setDamping(1,0);
         if(Boolean(param1) && Boolean(param2))
         {
            EffectCtrl.I.doDefenseEffect(param1,param2,this._fighter.defenseType);
         }
      }
      
      private function doBreakDefense(param1:HitVO, param2:Rectangle) : void
      {
         var _loc3_:Number = NaN;
         var _loc4_:Number = NaN;
         this._fighter.loseHp(param1.getDamage() / 10);
         if(param1.hurtType == 0)
         {
            this._beHitGap = 4;
         }
         if(param1.hurtType == 1)
         {
            this._beHitGap = 10;
         }
         this._fighter.isAllowBeHit = false;
         this._fighter.energyOverLoad = false;
         this._isDefense = false;
         var _loc5_:Number = param1.hitx;
         if(_loc5_ < 5)
         {
            _loc5_ = 5;
         }
         if(_loc5_ > 10)
         {
            _loc5_ = 10;
         }
         if(Boolean(param1.owner))
         {
            _loc5_ *= param1.owner.direct;
         }
         this._action.clearState();
         this._action.isHurting = true;
         this._hurtHoldFrame = 42;
         this._mc.goFrame("被打",true,7);
         this._fighter.actionState = 21;
         this._fighter.setVelocity(_loc5_);
         this._fighter.setDamping(0.1);
         if(Boolean(param1) && Boolean(param2))
         {
            _loc3_ = param2.x + param2.width / 2;
            _loc4_ = param2.y + param2.height / 2;
            EffectCtrl.I.doDefenseEffect(param1,param2,this._fighter.defenseType);
            EffectCtrl.I.doEffectById("break_def",_loc3_,_loc4_,this._fighter.direct);
         }
      }
      
      private function renderDefensHiting() : void
      {
         if(this._defenseHoldFrame > 0)
         {
            --this._defenseHoldFrame;
         }
         else if(this._fighter.getVecX() == 0)
         {
            this._action.isDefenseHiting = false;
         }
         else if(GameConfig.DIAG_CLASH_STUCK && this._holdLogTick++ % 30 == 0)
         {
            // P2 探针：硬直已归零但速度没归零 —— isDefenseHiting 会一直挂着（H1 判据）
            try
            {
               Debugger.log("[STUCK-HOLD] id=" + this._fighter.id + " vx=" + this._fighter.getVecX() + " damp=" + this._fighter.getDampingX() + " st=" + this._fighter.actionState + " act=" + this._doingAction);
            }
            catch(eHoldLog:Error)
            {
            }
         }
      }

      /**
       * 拼招卡死诊断（只在 GameConfig.DIAG_CLASH_STUCK 打开时执行）。
       * P3：isDefenseHiting 连续 >40 拍 —— H1；
       * P4：双方 actionState 都 = 20 连续 >60 拍 —— H2；
       * P5：防御态进出 —— 判断防御是攻击中途被弹开转进去的，还是收招后自己防的。
       * 节流：P3 每 30 拍、P4 每 60 拍各一行，正式包零影响。
       */
      private function renderStuckDiag() : void
      {
         var _loc1_:int = int(this._fighter.actionState);
         if(_loc1_ == 20 && this._lastDiagState != 20)
         {
            try
            {
               Debugger.log("[GUARD-ENTER] id=" + this._fighter.id + " from=" + this._lastDiagState + " dh=" + this._action.isDefenseHiting + " act=" + this._doingAction);
            }
            catch(eGuardIn:Error)
            {
            }
         }
         else if(_loc1_ != 20 && this._lastDiagState == 20)
         {
            try
            {
               Debugger.log("[GUARD-EXIT] id=" + this._fighter.id + " to=" + _loc1_ + " guardTicks=" + this._guardStuckStreak);
            }
            catch(eGuardOut:Error)
            {
            }
         }
         this._lastDiagState = _loc1_;
         if(this._action.isDefenseHiting)
         {
            ++this._defHitStreak;
            if(this._defHitStreak > 40 && this._defHitStreak % 30 == 0)
            {
               try
               {
                  Debugger.log("[STUCK-DEFHIT] id=" + this._fighter.id + " n=" + this._defHitStreak + " st=" + _loc1_ + " act=" + this._doingAction + " vx=" + this._fighter.getVecX() + " damp=" + this._fighter.getDampingX() + " hittable=" + this._fighter.isAllowBeHit + " slots=" + this.slotFlags());
               }
               catch(eDefHitLog:Error)
               {
               }
            }
         }
         else
         {
            this._defHitStreak = 0;
         }
         var _loc2_:* = null;
         if(_loc1_ == 20)
         {
            _loc2_ = this._fighter.getCurrentTarget();
            if(Boolean(_loc2_) && int(_loc2_.actionState) == 20)
            {
               ++this._guardStuckStreak;
               if(this._guardStuckStreak >= 60 && this._guardStuckStreak % 60 == 0)
               {
                  try
                  {
                     Debugger.log("[STUCK-GUARD] A=" + this._fighter.id + " B=" + _loc2_.id + " n=" + this._guardStuckStreak + " dist=" + Math.round(Math.abs(this._fighter.x - _loc2_.x)) + " dh=" + this._action.isDefenseHiting + " act=" + this._doingAction);
                  }
                  catch(eGuardLog:Error)
                  {
                  }
               }
            }
            else
            {
               this._guardStuckStreak = 0;
            }
         }
         else
         {
            this._guardStuckStreak = 0;
         }
      }

      /** 槽位快照：A=attack S=skill1 Z=zhao1 D=defense L=moveLeft R=moveRight，非空显示字母 */
      private function slotFlags() : String
      {
         var _loc1_:String = "";
         _loc1_ += Boolean(this._action.attack) ? "A" : "-";
         _loc1_ += Boolean(this._action.skill1) ? "S" : "-";
         _loc1_ += Boolean(this._action.zhao1) ? "Z" : "-";
         _loc1_ += Boolean(this._action.defense) ? "D" : "-";
         _loc1_ += Boolean(this._action.moveLeft) ? "L" : "-";
         _loc1_ += Boolean(this._action.moveRight) ? "R" : "-";
         return _loc1_;
      }
      
      private function renderCheckTargetHit() : void
      {
         var _loc1_:int = 0;
         var _loc2_:Rectangle = null;
         var _loc3_:String = this._action.hitTargetChecker;
         if(!_loc3_)
         {
            return;
         }
         var _loc4_:Rectangle = this._fighter.getCtrler().getHitCheckRect(_loc3_);
         if(!_loc4_)
         {
            return;
         }
         var _loc5_:Vector.<IGameSprite> = this._fighter.getTargets();
         if(!_loc5_)
         {
            return;
         }
         while(_loc1_ < _loc5_.length)
         {
            if(_loc5_[_loc1_] is FighterMain)
            {
               _loc2_ = _loc5_[_loc1_].getBodyArea();
               if(Boolean(_loc2_) && _loc4_.intersects(_loc2_))
               {
                  this.doAction(this._action.hitTarget);
               }
            }
            _loc1_++;
         }
      }
      
      private function allowCatch() : Boolean
      {
         var _loc1_:Number = NaN;
         var _loc2_:IGameSprite = this._fighter.getCurrentTarget();
         if(!_loc2_)
         {
            return false;
         }
         if(_loc2_ is FighterMain)
         {
            if((_loc2_ as FighterMain).actionState == 21)
            {
               return false;
            }
         }
         var _loc3_:Rectangle = _loc2_.getBodyArea();
         var _loc4_:Rectangle = this._fighter.getBodyArea();
         if(!_loc3_ || !_loc4_)
         {
            return false;
         }
         var _loc5_:Number = Math.abs(this._fighter.y - _loc2_.y);
         if(_loc4_.x < _loc3_.x)
         {
            if(this._fighter.direct < 0)
            {
               return false;
            }
            _loc1_ = _loc3_.x - (_loc4_.x + _loc4_.width);
         }
         else
         {
            if(this._fighter.direct > 0)
            {
               return false;
            }
            _loc1_ = _loc4_.x - (_loc3_.x + _loc3_.width);
         }
         return _loc1_ < 2 && _loc5_ < 1;
      }
      
      private function doHurtDownJump() : void
      {
         if(this._doingAction == "起身")
         {
            return;
         }
         if(this._fighter.currentHurtDamage() > 240)
         {
            return;
         }
         if(!this._fighter.hasEnergy(30))
         {
            return;
         }
         this._mc.stopHurtFly();
         this._fighter.useEnergy(30);
         var _loc1_:Number = Number(this._fighter.getVecX());
         this.doAction("起身");
         this._fighter.isAllowBeHit = false;
         this._fighter.setVelocity(_loc1_);
         this._fighter.setDamping(_loc1_ * 0.1);
         FighterEventDispatcher.dispatchEvent(this._fighter,"HURT_RESUME");
      }
      
      public function sayIntro() : void
      {
         if(this._mc.checkFrame("开场"))
         {
            this._fighter.actionState = 60;
            this._mc.goFrame("开场");
         }
         else
         {
            this.idle();
         }
      }
      
      public function doWin() : void
      {
         if(this._mc.checkFrame("胜利"))
         {
            this._fighter.actionState = 61;
            this._mc.goFrame("胜利");
         }
         else
         {
            this.idle();
         }
      }
      
      public function doLose() : void
      {
         if(this._mc.checkFrame("失败"))
         {
            this._fighter.actionState = 62;
            this._mc.goFrame("失败");
         }
         else
         {
            this.idle();
         }
      }
      
      private function doGhostStep() : void
      {
         if(this.startGhostStep())
         {
            this.move(8,0);
            this._mc.goFrame("走",true);
            this._ghostType = 0;
         }
      }
      
      private function doGhostJump() : void
      {
         if(this.startGhostStep())
         {
            this.move(0,-12);
            this.damping(0,0.1);
            this._mc.goFrame("跳",false);
            --this._action.jumpTimes;
            this._ghostType = 1;
         }
      }
      
      private function doGhostJumpDown() : void
      {
         if(this.startGhostStep())
         {
            this.move(0,15);
            this._mc.goFrame("落",false);
            this._ghostType = 2;
         }
      }
      
      private function startGhostStep() : Boolean
      {
         if(this._fighter.qi < 60)
         {
            return false;
         }
         if(!this._fighter.hasEnergy(80,true))
         {
            return false;
         }
         this._fighter.useQi(60);
         this._fighter.useEnergy(80);
         this._fighter.getCtrler().setDirectToTarget();
         this._ghostStepIng = true;
         this._ghostStepFrame = 30 * 0.4;
         this._fighter.isAllowBeHit = false;
         this._fighter.isCross = true;
         this.effectCtrler.ghostStep();
         return true;
      }
      
      private function renderGhostStep() : void
      {
         var _loc1_:Number = NaN;
         if(this._ghostStepFrame-- <= 0)
         {
            if(this._ghostType == 1)
            {
               _loc1_ = Number(this._fighter.getVecY());
               this._action.isJumping = false;
               this.endGhostStep();
               this._fighter.setVelocity(0,_loc1_);
               this._fighter.setDamping(0,-_loc1_ / 10);
               this.setAirMove(true);
               return;
            }
            this.endGhostStep();
         }
         if(this._ghostType == 2)
         {
            if(GameLogic.isTouchBottomFloor(this._fighter))
            {
               this.endGhostStep();
            }
         }
      }
      
      private function endGhostStep() : void
      {
         this._ghostStepIng = false;
         this.effectCtrler.endGhostStep();
         this._fighter.getCtrler().setDirectToTarget();
         this.idle();
      }
   }
}
