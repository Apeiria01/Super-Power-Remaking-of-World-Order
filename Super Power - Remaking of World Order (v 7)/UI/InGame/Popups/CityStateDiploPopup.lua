-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- City State Diplo Popup
--
-- Authors: Anton Strenger
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------

include( "IconSupport" );
include( "InfoTooltipInclude" );
include( "CityStateStatusHelper" );
include( "SaveUtils" );
include( "InstanceManager" );
MY_MOD_NAME = "Super Power";

local g_iMinorCivID = -1;
local g_iMinorCivTeamID = -1;
local m_PopupInfo = nil;
local m_bNewQuestAvailable = false;
local lastBackgroundImage = "citystatebackgroundculture.dds"
local WordWrapOffset = 19;
local WordWrapAnimOffset = 3;

local kiNoAction = 0;
local kiMadePeace = 1;
local kiBulliedGold = 2;
local kiBulliedUnit = 3;
local kiGiftedGold = 4;
local kiPledgedToProtect = 5;
local kiDeclaredWar = 6;
local kiRevokedProtection = 7;
local kiEconomicAid = 8;
local kiRevokedEconomicAid = 9;
local m_iLastAction = kiNoAction;
local m_iPendingAction = kiNoAction; -- For bullying dialog popups

-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- HANDLERS AND HELPERS
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
function SetButtonSize(textControl, buttonControl, animControl, buttonHL)

	--print(textControl:GetText());
	local sizeY = textControl:GetSizeY() + WordWrapOffset;
	buttonControl:SetSizeY(sizeY);
	animControl:SetSizeY(sizeY+WordWrapAnimOffset);
	buttonHL:SetSizeY(sizeY+WordWrapAnimOffset);
end

function UpdateButtonStack()
	Controls.GiveStack:CalculateSize();
    Controls.GiveStack:ReprocessAnchoring();
    
    Controls.TakeStack:CalculateSize();
    Controls.TakeStack:ReprocessAnchoring();
    
    Controls.ButtonStack:CalculateSize();
    Controls.ButtonStack:ReprocessAnchoring();
    
	Controls.ButtonScrollPanel:CalculateInternalSize();
end

function InputHandler( uiMsg, wParam, lParam )
    if uiMsg == KeyEvents.KeyDown then
        if wParam == Keys.VK_ESCAPE or wParam == Keys.VK_RETURN then
			if (Controls.BullyConfirm:IsHidden()) then
	            OnCloseButtonClicked();
			else
				m_iPendingAction = kiNoAction;
				Controls.BullyConfirm:SetHide(true);
            	Controls.BGBlock:SetHide(false);
			end
			return true;
        end
    end
end
ContextPtr:SetInputHandler( InputHandler );

function ShowHideHandler( bIsHide, bInitState )

    if( not bInitState ) then
 	   Controls.BackgroundImage:UnloadTexture();
       if( not bIsHide ) then
			Controls.BackgroundImage:SetTexture(lastBackgroundImage);
        	UI.incTurnTimerSemaphore();
        	Events.SerialEventGameMessagePopupShown(m_PopupInfo);
        else
            UI.decTurnTimerSemaphore();
            
            if(m_PopupInfo ~= nil) then
				Events.SerialEventGameMessagePopupProcessed.CallImmediate(m_PopupInfo.Type, 0);
			end
        end
    end
end
ContextPtr:SetShowHideHandler( ShowHideHandler );



-------------------------------------------------
-- On Event Received
-------------------------------------------------
function OnEventReceived( popupInfo )
	
	local bGreeting = popupInfo.Type == ButtonPopupTypes.BUTTONPOPUP_CITY_STATE_GREETING;
	local bMessage = popupInfo.Type == ButtonPopupTypes.BUTTONPOPUP_CITY_STATE_MESSAGE;
	local bDiplo = popupInfo.Type == ButtonPopupTypes.BUTTONPOPUP_CITY_STATE_DIPLO;
	
	if(not bMessage and not bDiplo) then
		return;
	end
	
	m_PopupInfo = popupInfo;	
	
    local iPlayer = popupInfo.Data1;
    local pPlayer = Players[iPlayer];
	local iTeam = pPlayer:GetTeam();
	local pTeam = Teams[iTeam];
	
	local iQuestFlags = popupInfo.Data2;
    
    g_iMinorCivID = iPlayer;
    g_iMinorCivTeamID = iTeam;
	
	m_iLastAction = kiNoAction;
	m_iPendingAction = kiNoAction;
	
	if (iQuestFlags == 1) then
		m_bNewQuestAvailable = true;
	else
		m_bNewQuestAvailable = false;
	end
	
	OnDisplay();
	
	UIManager:QueuePopup( ContextPtr, PopupPriority.CityStateDiplo );
end
Events.SerialEventGameMessagePopup.Add( OnEventReceived );

-------------------------------------------------
-- On Game Info Dirty
-------------------------------------------------
function OnGameDataDirty()

	if (ContextPtr:IsHidden()) then
		return;
	end
	
	OnDisplay();
	
end
Events.SerialEventGameDataDirty.Add(OnGameDataDirty);

local iFoodPrice = 3;
local iFoodGrowthRate = 30;

-------------------------------------------------
-- On Display
-------------------------------------------------
function OnDisplay()
    
	-- print("Displaying City State Diplo Popup");
    
    local iActivePlayer = Game.GetActivePlayer();
    local pActivePlayer = Players[iActivePlayer];
    local iActiveTeam = Game.GetActiveTeam();
    local pActiveTeam = Teams[iActiveTeam];
    
    local iPlayer = g_iMinorCivID;
    local pPlayer = Players[iPlayer];
	local iTeam = g_iMinorCivTeamID;
	local pTeam = Teams[iTeam];
	local sMinorCivType = pPlayer:GetMinorCivType();
	
	local strShortDescKey = pPlayer:GetCivilizationShortDescriptionKey();
	
	local bAllies = pPlayer:IsAllies(iActivePlayer);
	local bFriends = pPlayer:IsFriends(iActivePlayer);

	local pActivePlayerCapital = pActivePlayer:GetCapitalCity();
	local iGrowthThreshold = pActivePlayerCapital:GrowthThreshold();
	local iFoodToBuy = iGrowthThreshold * iFoodGrowthRate / 100;
	local iGoldToPay = iFoodToBuy * iFoodPrice;
	local iLastBuyFoodTurn = pActivePlayer:GetLastVeniceBuyFoodTurn();
	local bIsVenice = pActivePlayer:GetCivilizationType() == GameInfoTypes.CIVILIZATION_VENICE;
	local bShowBuyFood = bIsVenice and bAllies;
	local bCanBuyFood = bAllies and 
		bIsVenice and 
		(iLastBuyFoodTurn == nil or iLastBuyFoodTurn < Game.GetGameTurn()) and pActivePlayer:GetGold() >= iGoldToPay;
	
	-- At war?
	local bWar = pActiveTeam:IsAtWar(iTeam);

	-- Update colors
	local primaryColor, secondaryColor = pPlayer:GetPlayerColors();
	primaryColor, secondaryColor = secondaryColor, primaryColor;
	local textColor = {x = primaryColor.x, y = primaryColor.y, z = primaryColor.z, w = 1};

	-- Title
	strTitle = Locale.ConvertTextKey("{"..pPlayer:GetCivilizationShortDescriptionKey()..":upper}");
	Controls.TitleLabel:SetText(strTitle);
	Controls.TitleLabel:SetColor(textColor, 0);
	
	civType = pPlayer:GetCivilizationType();
	civInfo = GameInfo.Civilizations[civType];

	local trait = GameInfo.MinorCivilizations[sMinorCivType].MinorCivTrait;
	Controls.TitleIcon:SetTexture(GameInfo.MinorCivTraits[trait].TraitTitleIcon);
	
	-- Set Background Image
	lastBackgroundImage = GameInfo.MinorCivTraits[trait].BackgroundImage;
	Controls.BackgroundImage:SetTexture(lastBackgroundImage);
	
	local iconColor = textColor;
	IconHookup( civInfo.PortraitIndex, 32, civInfo.AlphaIconAtlas, Controls.CivIcon );
	Controls.CivIcon:SetColor(iconColor);
	
	local strStatusText = GetCityStateStatusText(iActivePlayer, iPlayer);
	local strStatusTT = GetCityStateStatusToolTip(iActivePlayer, iPlayer, true);
	Controls.StatusIcon:SetTexture(GameInfo.MinorCivTraits[trait].TraitIcon);
	UpdateCityStateStatusUI(iActivePlayer, iPlayer, Controls.PositiveStatusMeter, Controls.NegativeStatusMeter, Controls.StatusMeterMarker, Controls.StatusIconBG);
	Controls.StatusInfo:SetText(strStatusText);
	Controls.StatusInfo:SetToolTipString(strStatusTT);
	Controls.StatusLabel:SetToolTipString(strStatusTT);
	Controls.StatusIconBG:SetToolTipString(strStatusTT);
	Controls.PositiveStatusMeter:SetToolTipString(strStatusTT);
	Controls.NegativeStatusMeter:SetToolTipString(strStatusTT);
	
	-- Trait
	local strTraitText = GetCityStateTraitText(iPlayer);
	local strTraitTT = GetCityStateTraitToolTip(iPlayer);
	
	strTraitText = "[COLOR_POSITIVE_TEXT]" .. strTraitText .. "[ENDCOLOR]";
	
	Controls.TraitInfo:SetText(strTraitText);
	Controls.TraitInfo:SetToolTipString(strTraitTT);
	Controls.TraitLabel:SetToolTipString(strTraitTT);
	
	-- Personality
	local strPersonalityText = "";
	local strPersonalityTT = "";
	local iPersonality = pPlayer:GetPersonality();
	if (iPersonality == MinorCivPersonalityTypes.MINOR_CIV_PERSONALITY_FRIENDLY) then
		strPersonalityText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_FRIENDLY");
		strPersonalityTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_FRIENDLY_TT");
	elseif (iPersonality == MinorCivPersonalityTypes.MINOR_CIV_PERSONALITY_NEUTRAL) then
		strPersonalityText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_NEUTRAL");
		strPersonalityTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_NEUTRAL_TT");
	elseif (iPersonality == MinorCivPersonalityTypes.MINOR_CIV_PERSONALITY_HOSTILE) then
		strPersonalityText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_HOSTILE");
		strPersonalityTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_HOSTILE_TT");
	elseif (iPersonality == MinorCivPersonalityTypes.MINOR_CIV_PERSONALITY_IRRATIONAL) then
		strPersonalityText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_IRRATIONAL");
		strPersonalityTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_IRRATIONAL_TT");
	end
	
	strPersonalityText = "[COLOR_POSITIVE_TEXT]" .. strPersonalityText .. "[ENDCOLOR]";
	
	Controls.PersonalityInfo:SetText(strPersonalityText);
	Controls.PersonalityInfo:SetToolTipString(strPersonalityTT);
	Controls.PersonalityLabel:SetToolTipString(strPersonalityTT);
	
	-- Ally Status
	local iAlly = pPlayer:GetAlly();
	local bHideIcon = true;
	local bHideText = true;
	if (iAlly ~= nil and iAlly ~= -1) then
		if (iAlly ~= iActivePlayer) then
			if (Teams[Players[iAlly]:GetTeam()]:IsHasMet(Game.GetActiveTeam())) then
				bHideIcon = false;
				CivIconHookup(iAlly, 32, Controls.AllyIcon, Controls.AllyIconBG, Controls.AllyIconShadow, false, true);
			else
				bHideIcon = false;
				CivIconHookup(-1, 32, Controls.AllyIcon, Controls.AllyIconBG, Controls.AllyIconShadow, false, true);
			end
		else
			bHideText = false;
		end
	else
		bHideText = false;
	end
	local strAlly = GetAllyText(iActivePlayer, iPlayer);
	Controls.AllyText:SetText(strAlly);
	local strAllyTT = GetAllyToolTip(iActivePlayer, iPlayer);
	Controls.AllyIcon:SetToolTipString(strAllyTT);
	Controls.AllyIconBG:SetToolTipString(strAllyTT);
	Controls.AllyIconShadow:SetToolTipString(strAllyTT);
	Controls.AllyText:SetToolTipString(strAllyTT);
	Controls.AllyLabel:SetToolTipString(strAllyTT);
	Controls.AllyIconContainer:SetHide(bHideIcon);
	Controls.AllyText:SetHide(bHideText);
	
	-- Nearby Resources
	local pCapital = pPlayer:GetCapitalCity();
	if (pCapital ~= nil) then
		
		local strResourceText = "";
		
		local iNumResourcesFound = 0;
		
		local thisX = pCapital:GetX();
		local thisY = pCapital:GetY();
		
		local iRange = GameDefines["MINOR_CIV_RESOURCE_SEARCH_RADIUS"]; --5
		local iCloseRange = math.floor(iRange/2); --2
		local tResourceList = {};
		
		for iDX = -iRange, iRange, 1 do
			for iDY = -iRange, iRange, 1 do
				local pTargetPlot = Map.GetPlotXY(thisX, thisY, iDX, iDY);
				
				if pTargetPlot ~= nil then
					
					local iOwner = pTargetPlot:GetOwner();
					
					if (iOwner == iPlayer or iOwner == -1) then
						local plotX = pTargetPlot:GetX();
						local plotY = pTargetPlot:GetY();
						local plotDistance = Map.PlotDistance(thisX, thisY, plotX, plotY);
						
						if (plotDistance <= iRange and (plotDistance <= iCloseRange or iOwner == iPlayer)) then
							
							local iResourceType = pTargetPlot:GetResourceType(Game.GetActiveTeam());
							
							if (iResourceType ~= -1) then
								
								if (Game.GetResourceUsageType(iResourceType) ~= ResourceUsageTypes.RESOURCEUSAGE_BONUS) then
									
									if (tResourceList[iResourceType] == nil) then
										tResourceList[iResourceType] = 0;
									end
									
									tResourceList[iResourceType] = tResourceList[iResourceType] + pTargetPlot:GetNumResource();
									
								end
							end
						end
					end
					
				end
			end
		end
		
		for iResourceType, iAmount in pairs(tResourceList) do
			if (iNumResourcesFound > 0) then
				strResourceText = strResourceText .. ", ";
			end
			local pResource = GameInfo.Resources[iResourceType];
			strResourceText = strResourceText .. pResource.IconString .. " [COLOR_POSITIVE_TEXT]" .. Locale.ConvertTextKey(pResource.Description) .. " (" .. iAmount .. ") [ENDCOLOR]";
			iNumResourcesFound = iNumResourcesFound + 1;
		end	
		
		Controls.ResourcesInfo:SetText(strResourceText);
		
		Controls.ResourcesLabel:SetHide(false);
		Controls.ResourcesInfo:SetHide(false);
		
		local strResourceTextTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_RESOURCES_TT");
		Controls.ResourcesInfo:SetToolTipString(strResourceTextTT);
		Controls.ResourcesLabel:SetToolTipString(strResourceTextTT);
		
	else
		Controls.ResourcesLabel:SetHide(true);
		Controls.ResourcesInfo:SetHide(true);
	end

	-- Body text
	local strText;
	
	-- Active Quests
	UpdateActiveQuests();
	
	-- Peace
	if (not bWar) then
		
		-- Were we sent here because we clicked a notification for a new quest?
		if (m_iLastAction == kiNoAction and m_bNewQuestAvailable) then
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_HELLO_QUEST_MESSAGE");
		
		-- Did we just make peace?
		elseif (m_iLastAction == kiMadePeace) then
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_PEACE_JUST_MADE");
			
		-- Did we just bully gold?
		elseif (m_iLastAction == kiBulliedGold) then
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_JUST_BULLIED");
		
		-- Did we just bully a worker?
		elseif (m_iLastAction == kiBulliedUnit) then
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_JUST_BULLIED_WORKER");
		
		-- Did we just give gold?
		elseif (m_iLastAction == kiGiftedGold) then
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_JUST_SUPPORTED");
		
		-- Did we just PtP?
		elseif (m_iLastAction == kiPledgedToProtect) then
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PLEDGE_RESPONSE");
		
		-- Did we just revoke a PtP?
		elseif (m_iLastAction == kiRevokedProtection) then
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_JUST_REVOKED_PROTECTION");
		
		-- Normal peaceful hello, with info about active quests
		else
			local iPersonality = pPlayer:GetPersonality();
			
			if (pPlayer:IsProtectedByMajor(iActivePlayer)) then
				strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_HELLO_PEACE_PROTECTED");
			elseif (iPersonality == MinorCivPersonalityTypes.MINOR_CIV_PERSONALITY_FRIENDLY) then
				strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_HELLO_PEACE_FRIENDLY");
			elseif (iPersonality == MinorCivPersonalityTypes.MINOR_CIV_PERSONALITY_NEUTRAL) then
				strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_HELLO_PEACE_NEUTRAL");
			elseif (iPersonality == MinorCivPersonalityTypes.MINOR_CIV_PERSONALITY_HOSTILE) then
				strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_HELLO_PEACE_HOSTILE");
			elseif (iPersonality == MinorCivPersonalityTypes.MINOR_CIV_PERSONALITY_IRRATIONAL) then
				strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_HELLO_PEACE_IRRATIONAL");
			end
		
			local strQuestString = "";
			local strWarString = "";
			
			local iNumPlayersAtWar = 0;
			
			-- Loop through all the Majors the active player knows
			for iPlayerLoop = 0, GameDefines.MAX_MAJOR_CIVS-1, 1 do
				
				pOtherPlayer = Players[iPlayerLoop];
				iOtherTeam = pOtherPlayer:GetTeam();
				
				-- Don't test war with active player!
				if (iPlayerLoop ~= iActivePlayer) then
					if (pOtherPlayer:IsAlive()) then
						if (pTeam:IsAtWar(iOtherTeam)) then
							if (pPlayer:IsMinorWarQuestWithMajorActive(iPlayerLoop)) then
								if (iNumPlayersAtWar ~= 0) then
									strWarString = strWarString .. ", "
								end
								strWarString = strWarString .. Locale.ConvertTextKey(pOtherPlayer:GetNameKey());
								
								iNumPlayersAtWar = iNumPlayersAtWar + 1;
							end
						end
					end
				end
			end
		end
		
		-- Tell the City State to stop gifting us Units (if they are)
		Controls.NoUnitSpawningButton:SetHide(true);
		if (pPlayer:GetMinorCivTrait() == MinorCivTraitTypes.MINOR_CIV_TRAIT_MILITARISTIC) then
			if (bFriends) then
				Controls.NoUnitSpawningButton:SetHide(false);
				
				-- Player has said to turn it off
				local strSpawnText;
				if (pPlayer:IsMinorCivUnitSpawningDisabled(iActivePlayer)) then
					strSpawnText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_TURN_SPAWNING_ON");
				else
					strSpawnText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_TURN_SPAWNING_OFF");
				end
				
				Controls.NoUnitSpawningLabel:SetText(strSpawnText);
			end
		end

		Controls.VeniceBuyFoodButton:SetHide(true);
		if bShowBuyFood then
			Controls.VeniceBuyFoodButton:SetHide(false);
			if bCanBuyFood then
				Controls.VeniceBuyFoodButton:SetDisabled(false);
				Controls.VeniceBuyFoodLabel:SetText(Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_VENICE_BUY_FOOD", iFoodToBuy, iGoldToPay));
				Controls.VeniceBuyFoodButton:LocalizeAndSetToolTip("TXT_KEY_POP_CSTATE_VENICE_BUY_FOOD_TT", iGrowthThreshold,
				iFoodGrowthRate, iFoodToBuy, iFoodPrice, iGoldToPay);
			else
				Controls.VeniceBuyFoodButton:SetDisabled(true);
				Controls.VeniceBuyFoodLabel:SetText(Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_VENICE_BUY_FOOD", iFoodToBuy, iGoldToPay));
				Controls.VeniceBuyFoodButton:LocalizeAndSetToolTip("TXT_KEY_POP_CSTATE_VENICE_BUY_FOOD_DISABLE_TT");
			end

		end
		
		Controls.GiveButton:SetHide(false);
		Controls.TakeButton:SetHide(false);
		Controls.PeaceButton:SetHide(true);
		Controls.WarButton:SetHide(false);
		Controls.InfluenceButton:SetHide(false);

	-- War
	else
		
		-- Warmongering player
		if (pPlayer:IsPeaceBlocked(iActiveTeam)) then
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_HELLO_WARMONGER");
			Controls.PeaceButton:SetHide(true);
			
		-- Normal War
		else
			strText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_DIPLO_HELLO_WAR");
			Controls.PeaceButton:SetHide(false);
		end
		
		Controls.GiveButton:SetHide(true);
		Controls.TakeButton:SetHide(true);
		Controls.WarButton:SetHide(true);
		Controls.NoUnitSpawningButton:SetHide(true);
		Controls.VeniceBuyFoodButton:SetHide(true);
		
	end
	
	-- Pledge to Protect
	local bShowPledgeButton = false;
	local bEnablePledgeButton = false;
	local bShowRevokeButton = false;
	local bEnableRevokeButton = false;
	local strProtectButton = Locale.Lookup("TXT_KEY_POP_CSTATE_PLEDGE_TO_PROTECT");
	local strProtectTT = Locale.Lookup("TXT_KEY_POP_CSTATE_PLEDGE_TT", GameDefines.MINOR_FRIENDSHIP_ANCHOR_MOD_PROTECTED, 10); --antonjs: todo: xml
	local strRevokeProtectButton = Locale.Lookup("TXT_KEY_POP_CSTATE_REVOKE_PROTECTION");
	local strRevokeProtectTT = Locale.Lookup("TXT_KEY_POP_CSTATE_REVOKE_PROTECTION_TT");
	
	if (not bWar) then
		-- PtP in effect
		if (pPlayer:IsProtectedByMajor(iActivePlayer)) then
			bShowRevokeButton = true;
			-- Can we revoke it?
			if (pPlayer:CanMajorWithdrawProtection(iActivePlayer)) then
				bEnableRevokeButton = true;
			else
				bEnableRevokeButton = false;
				strRevokeProtectButton = "[COLOR_WARNING_TEXT]" .. strRevokeProtectButton .. "[ENDCOLOR]";
				local iTurnsCommitted = (pPlayer:GetTurnLastPledgedProtectionByMajor(iActivePlayer) + 10) - Game.GetGameTurn(); --antonjs: todo: xml
				strRevokeProtectTT = strRevokeProtectTT .. Locale.Lookup("TXT_KEY_POP_CSTATE_REVOKE_PROTECTION_DISABLED_COMMITTED_TT", iTurnsCommitted);
			end
		-- No PtP
		else
			bShowPledgeButton = true;
			-- Can we pledge?
			if (pPlayer:CanMajorStartProtection(iActivePlayer)) then
				bEnablePledgeButton = true;
			else
				bEnablePledgeButton = false;
				strProtectButton = "[COLOR_WARNING_TEXT]" .. strProtectButton .. "[ENDCOLOR]";
				local iLastTurnPledgeBroken = pPlayer:GetTurnLastPledgeBrokenByMajor(iActivePlayer);
				if (iLastTurnPledgeBroken >= 0) then -- (-1) means never happened
					local iTurnsUntilRecovered = (iLastTurnPledgeBroken + 20) - Game.GetGameTurn(); --antonjs: todo: xml
					strProtectTT = strProtectTT .. Locale.Lookup("TXT_KEY_POP_CSTATE_PLEDGE_DISABLED_MISTRUST_TT", iTurnsUntilRecovered);
				else
					local iMinimumInfForPledge = GameDefines["FRIENDSHIP_THRESHOLD_CAN_PLEDGE_TO_PROTECT"];
					strProtectTT = strProtectTT .. Locale.Lookup("TXT_KEY_POP_CSTATE_PLEDGE_DISABLED_INFLUENCE_TT", iMinimumInfForPledge);
				end
			end
		end
	end
	Controls.PledgeAnim:SetHide(not bEnablePledgeButton);
	Controls.PledgeButton:SetHide(not bShowPledgeButton);
	if (bShowPledgeButton) then
		Controls.PledgeLabel:SetText(strProtectButton);
		Controls.PledgeButton:SetToolTipString(strProtectTT);
	end
	Controls.RevokePledgeAnim:SetHide(not bEnableRevokeButton);
	Controls.RevokePledgeButton:SetHide(not bShowRevokeButton);
	if (bShowRevokeButton) then
		Controls.RevokePledgeLabel:SetText(strRevokeProtectButton);
		Controls.RevokePledgeButton:SetToolTipString(strRevokeProtectTT);
	end

	-- Economic Aid (Super Power V11)
	local bShowAidButton = false;
	local bEnableAidButton = false;
	local bShowRevokeAidButton = false;
	local bEnableRevokeAidButton = false;
	local strAidButton = Locale.Lookup("TXT_KEY_POP_CSTATE_ECONOMIC_AID");
	local strAidTT = Locale.Lookup("TXT_KEY_POP_CSTATE_ECONOMIC_AID_TT", Game.GetEconomicAidWorldEra());
	local strRevokeAidButton = Locale.Lookup("TXT_KEY_POP_CSTATE_ECONOMIC_AID_REVOKE");
	local strRevokeAidTT = Locale.Lookup("TXT_KEY_POP_CSTATE_ECONOMIC_AID_REVOKE_TT");

	if (not bWar and Game.IsEconomicAidActive()) then
		-- Round status: all city-states share the same global round; show which round
		-- we are in and how many turns remain before the next round starts.
		local strRoundStatus = Locale.Lookup("TXT_KEY_POP_CSTATE_ECONOMIC_AID_ROUND_STATUS", Game.GetEconomicAidRound(), Game.GetEconomicAidRoundTurnsLeft());
		Controls.EconomicAidRoundLabel:SetText(strRoundStatus);
		Controls.EconomicAidRoundLabel:SetHide(false);
		Controls.EconomicAidRoundLine:SetHide(false);
		-- Already providing aid
		if (pPlayer:IsEconomicAidFromMajor(iActivePlayer)) then
			bShowRevokeAidButton = true;
			if (pPlayer:CanMajorWithdrawEconomicAid(iActivePlayer)) then
				bEnableRevokeAidButton = true;
			else
				bEnableRevokeAidButton = false;
			end
		-- Not providing aid
		else
			bShowAidButton = true;
			if (pPlayer:CanMajorStartEconomicAid(iActivePlayer)) then
				bEnableAidButton = true;
			else
				bEnableAidButton = false;
				strAidButton = "[COLOR_WARNING_TEXT]" .. strAidButton .. "[ENDCOLOR]";
				if (not pPlayer:IsEconomicAidOpenThisRound()) then
					strAidTT = strAidTT .. Locale.Lookup("TXT_KEY_POP_CSTATE_ECONOMIC_AID_DISABLED_CLOSED_TT");
				else
					strAidTT = strAidTT .. Locale.Lookup("TXT_KEY_POP_CSTATE_ECONOMIC_AID_DISABLED_LOCKED_TT");
				end
			end
		end
	else
		Controls.EconomicAidRoundLabel:SetHide(true);
		Controls.EconomicAidRoundLine:SetHide(true);
	end
	Controls.AidAnim:SetHide(not bEnableAidButton);
	Controls.AidButton:SetHide(not bShowAidButton);
	if (bShowAidButton) then
		Controls.AidLabel:SetText(strAidButton);
		Controls.AidButton:SetToolTipString(strAidTT);
	end
	Controls.RevokeAidAnim:SetHide(not bEnableRevokeAidButton);
	Controls.RevokeAidButton:SetHide(not bShowRevokeAidButton);
	if (bShowRevokeAidButton) then
		Controls.RevokeAidLabel:SetText(strRevokeAidButton);
		Controls.RevokeAidButton:SetToolTipString(strRevokeAidTT);
	end

	-- Aid point spending (Super Power V11): entry point to the aid-point submenu, shown only
	-- while the active player has aid points banked with this city-state.
	RefreshAidPoints();

	if (Game.IsOption(GameOptionTypes.GAMEOPTION_ALWAYS_WAR)) then
		Controls.PeaceButton:SetHide(true);
	end
	if (Game.IsOption(GameOptionTypes.GAMEOPTION_ALWAYS_PEACE)) then
		Controls.WarButton:SetHide(true);
	end
	if (Game.IsOption(GameOptionTypes.GAMEOPTION_NO_CHANGING_WAR_PEACE)) then
		Controls.PeaceButton:SetHide(true);
		Controls.WarButton:SetHide(true);
	end
	
	-- Buyout (Austria UA). Super Power V11: the buyout also burns aid points banked with this
	-- city-state, and annexing permanently grants us its ally-tier unique ability.
	local iBuyoutCost = pPlayer:GetBuyoutCost(iActivePlayer);
	local iAnnexAidCost = pActivePlayer:GetAidPointCost(AidPointActionTypes.AID_POINT_ACTION_ANNEX_CITY_STATE);
	local iAnnexAidPoints = pPlayer:GetEconomicAidPoints(iActivePlayer);
	local strButtonLabel = Locale.ConvertTextKey( "TXT_KEY_POP_CSTATE_BUYOUT");
	local strToolTip = Locale.ConvertTextKey( "TXT_KEY_POP_CSTATE_BUYOUT_TT", iBuyoutCost, iAnnexAidCost );
	if (pPlayer:CanMajorBuyout(iActivePlayer) and not bWar) then
		Controls.BuyoutButton:SetHide(false);
		Controls.BuyoutAnim:SetHide(false);
	elseif (pActivePlayer:IsAbleToAnnexCityStates() and not bWar) then
		strButtonLabel = "[COLOR_WARNING_TEXT]" .. strButtonLabel .. "[ENDCOLOR]";
		if (pPlayer:GetAlly() ~= iActivePlayer) then
			strToolTip = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_BUYOUT_DISABLED_TT", GameDefines.MINOR_CIV_BUYOUT_TURNS, iBuyoutCost);
		elseif (pPlayer:GetAlliedTurns() < GameDefines.MINOR_CIV_BUYOUT_TURNS) then
			strToolTip = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_BUYOUT_DISABLED_ALLY_TT", GameDefines.MINOR_CIV_BUYOUT_TURNS, pPlayer:GetAlliedTurns(), iBuyoutCost);
		elseif (iAnnexAidCost > 0 and iAnnexAidPoints < iAnnexAidCost) then
			-- Everything else is satisfied and only the aid points are short: say exactly that,
			-- instead of falling through to the generic "must be allied for N turns" text.
			strToolTip = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_BUYOUT_DISABLED_AID_TT", iBuyoutCost, iAnnexAidCost, iAnnexAidPoints);
		else
			strToolTip = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_BUYOUT_DISABLED_TT", GameDefines.MINOR_CIV_BUYOUT_TURNS, iBuyoutCost);
		end
		--antonjs: todo: disable button entirely, in case bWar doesn't update in time for the callback to disallow buyout in wartime
		Controls.BuyoutButton:SetHide(false);
		Controls.BuyoutAnim:SetHide(true);
	else
		Controls.BuyoutButton:SetHide(true);
	end
	Controls.BuyoutLabel:SetText( strButtonLabel )
	Controls.BuyoutButton:SetToolTipString( strToolTip );

	-- Faith Belief Purchase (Wittenberg CS UA: buy a self-chosen belief to add to the ally-led religion)
	local iBeliefPurchaseCost = Game.GetCityStateFaithBeliefPurchaseCost(g_iMinorCivID);
	local bShowBeliefPurchaseButton = (iBeliefPurchaseCost > 0);
	local bEnableBeliefPurchaseButton = bShowBeliefPurchaseButton and (pActivePlayer:GetFaith() >= iBeliefPurchaseCost);
	local strBeliefPurchaseButton = Locale.Lookup("TXT_KEY_POP_CSTATE_BELIEF_PURCHASE") .. " (" .. iBeliefPurchaseCost .. "[ICON_FAITH])";
	local strBeliefPurchaseTT = Locale.Lookup("TXT_KEY_POP_CSTATE_BELIEF_PURCHASE_TT", iBeliefPurchaseCost);
	if (bShowBeliefPurchaseButton and not bEnableBeliefPurchaseButton) then
		strBeliefPurchaseButton = "[COLOR_WARNING_TEXT]" .. strBeliefPurchaseButton .. "[ENDCOLOR]";
	end
	Controls.BeliefPurchaseAnim:SetHide(not bEnableBeliefPurchaseButton);
	Controls.BeliefPurchaseButton:SetHide(not bShowBeliefPurchaseButton);
	if (bShowBeliefPurchaseButton) then
		Controls.BeliefPurchaseLabel:SetText(strBeliefPurchaseButton);
		Controls.BeliefPurchaseButton:SetToolTipString(strBeliefPurchaseTT);
	end

	-- Faith Pantheon Purchase (La Venta CS UA: buy an idle pantheon belief to add to the ally-led religion)
	local iPantheonPurchaseCost = Game.GetCityStateFaithPantheonPurchaseCost(g_iMinorCivID);
	local bShowPantheonPurchaseButton = (iPantheonPurchaseCost > 0);
	local bEnablePantheonPurchaseButton = bShowPantheonPurchaseButton and (pActivePlayer:GetFaith() >= iPantheonPurchaseCost);
	local strPantheonPurchaseButton = Locale.Lookup("TXT_KEY_POP_CSTATE_PANTHEON_PURCHASE") .. " (" .. iPantheonPurchaseCost .. "[ICON_FAITH])";
	local strPantheonPurchaseTT = Locale.Lookup("TXT_KEY_POP_CSTATE_PANTHEON_PURCHASE_TT", iPantheonPurchaseCost);
	if (bShowPantheonPurchaseButton and not bEnablePantheonPurchaseButton) then
		strPantheonPurchaseButton = "[COLOR_WARNING_TEXT]" .. strPantheonPurchaseButton .. "[ENDCOLOR]";
	end
	Controls.PantheonPurchaseAnim:SetHide(not bEnablePantheonPurchaseButton);
	Controls.PantheonPurchaseButton:SetHide(not bShowPantheonPurchaseButton);
	if (bShowPantheonPurchaseButton) then
		Controls.PantheonPurchaseLabel:SetText(strPantheonPurchaseButton);
		Controls.PantheonPurchaseButton:SetToolTipString(strPantheonPurchaseTT);
	end

	Controls.DescriptionLabel:SetText(strText);
	
	SetButtonSize(Controls.PeaceLabel, Controls.PeaceButton, Controls.PeaceAnim, Controls.PeaceButtonHL);
	SetButtonSize(Controls.GiveLabel, Controls.GiveButton, Controls.GiveAnim, Controls.GiveButtonHL);
	SetButtonSize(Controls.TakeLabel, Controls.TakeButton, Controls.TakeAnim, Controls.TakeButtonHL);
	SetButtonSize(Controls.WarLabel, Controls.WarButton, Controls.WarAnim, Controls.WarButtonHL);
	SetButtonSize(Controls.PledgeLabel, Controls.PledgeButton, Controls.PledgeAnim, Controls.PledgeButtonHL);
	SetButtonSize(Controls.RevokePledgeLabel, Controls.RevokePledgeButton, Controls.RevokePledgeAnim, Controls.RevokePledgeButtonHL);
	SetButtonSize(Controls.AidLabel, Controls.AidButton, Controls.AidAnim, Controls.AidButtonHL);
	SetButtonSize(Controls.RevokeAidLabel, Controls.RevokeAidButton, Controls.RevokeAidAnim, Controls.RevokeAidButtonHL);
	SetButtonSize(Controls.VeniceBuyFoodLabel, Controls.VeniceBuyFoodButton, Controls.VeniceBuyFoodAnim, Controls.VeniceBuyFoodButtonHL);
	SetButtonSize(Controls.NoUnitSpawningLabel, Controls.NoUnitSpawningButton, Controls.NoUnitSpawningAnim, Controls.NoUnitSpawningButtonHL);
	SetButtonSize(Controls.BuyoutLabel, Controls.BuyoutButton, Controls.BuyoutAnim, Controls.BuyoutButtonHL);
	SetButtonSize(Controls.BeliefPurchaseLabel, Controls.BeliefPurchaseButton, Controls.BeliefPurchaseAnim, Controls.BeliefPurchaseButtonHL);
	SetButtonSize(Controls.PantheonPurchaseLabel, Controls.PantheonPurchaseButton, Controls.PantheonPurchaseAnim, Controls.PantheonPurchaseButtonHL);
	SetButtonSize(Controls.InfluenceLabel, Controls.InfluenceButton, Controls.InfluenceAnim, Controls.InfluenceButtonHL);
	SetButtonSize(Controls.AidSpendLabel, Controls.AidSpendButton, Controls.AidSpendAnim, Controls.AidSpendButtonHL);

	Controls.GiveStack:SetHide(true);
	Controls.TakeStack:SetHide(true);
	Controls.InfluenceStack:SetHide(true);
	Controls.AidSpendStack:SetHide(true);
	Controls.ButtonStack:SetHide(false);

	UpdateButtonStack();
end

function UpdateActiveQuests()
	local iActivePlayer = Game.GetActivePlayer();
	local sIconText = GetActiveQuestText(iActivePlayer, g_iMinorCivID);
	local sToolTipText = GetActiveQuestToolTip(iActivePlayer, g_iMinorCivID);
	
	Controls.QuestInfo:SetText(sIconText);
	Controls.QuestInfo:SetToolTipString(sToolTipText);
	Controls.QuestLabel:SetToolTipString(sToolTipText);
end

-------------------------------------------------
-- On Quest Info Clicked
-------------------------------------------------
function OnQuestInfoClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local pMinor = Players[g_iMinorCivID];
	if (pMinor) then
		if (pMinor:IsMinorCivDisplayedQuestForPlayer(iActivePlayer, GameInfoTypes.MINOR_CIV_QUEST_KILL_CAMP)) then
			local iQuestData1 = pMinor:GetQuestData1(iActivePlayer, GameInfoTypes.MINOR_CIV_QUEST_KILL_CAMP);
			local iQuestData2 = pMinor:GetQuestData2(iActivePlayer, GameInfoTypes.MINOR_CIV_QUEST_KILL_CAMP);
			local pPlot = Map.GetPlot(iQuestData1, iQuestData2);
			if (pPlot) then
				UI.LookAt(pPlot, 0);
				local hex = ToHexFromGrid(Vector2(pPlot:GetX(), pPlot:GetY()));
				Events.GameplayFX(hex.x, hex.y, -1);
			end
		end
	end
end
Controls.QuestInfo:RegisterCallback( Mouse.eLClick, OnQuestInfoClicked );

-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- MAIN MENU
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------

----------------------------------------------------------------
-- Pledge
----------------------------------------------------------------
function OnPledgeButtonClicked ()
	
	local iActivePlayer = Game.GetActivePlayer();
	local pPlayer = Players[g_iMinorCivID];
	
	if (pPlayer:CanMajorStartProtection(iActivePlayer)) then
		Game.DoMinorPledgeProtection(Game.GetActivePlayer(), g_iMinorCivID, true);
		m_iLastAction = kiPledgedToProtect;
	end
end
Controls.PledgeButton:RegisterCallback( Mouse.eLClick, OnPledgeButtonClicked );

----------------------------------------------------------------
-- Revoke Pledge
----------------------------------------------------------------
function OnRevokePledgeButtonClicked ()

	local iActivePlayer = Game.GetActivePlayer();
	local pPlayer = Players[g_iMinorCivID];

	if (pPlayer:CanMajorWithdrawProtection(iActivePlayer)) then
		Game.DoMinorPledgeProtection(iActivePlayer, g_iMinorCivID, false);
		m_iLastAction = kiRevokedProtection;
	end
end
Controls.RevokePledgeButton:RegisterCallback( Mouse.eLClick, OnRevokePledgeButtonClicked );

----------------------------------------------------------------
-- Economic Aid (Super Power V11)
----------------------------------------------------------------
function OnAidButtonClicked ()
	local iActivePlayer = Game.GetActivePlayer();
	local pPlayer = Players[g_iMinorCivID];

	if (pPlayer:CanMajorStartEconomicAid(iActivePlayer)) then
		Game.DoMinorEconomicAid(iActivePlayer, g_iMinorCivID, true);
		m_iLastAction = kiEconomicAid;
	end
end
Controls.AidButton:RegisterCallback( Mouse.eLClick, OnAidButtonClicked );

function OnRevokeAidButtonClicked ()
	local iActivePlayer = Game.GetActivePlayer();
	local pPlayer = Players[g_iMinorCivID];

	if (pPlayer:CanMajorWithdrawEconomicAid(iActivePlayer)) then
		local pMinor = Players[g_iMinorCivID];
		local cityStateName = Locale.Lookup(pMinor:GetCivilizationShortDescriptionKey());
		Controls.BullyConfirmLabel:SetText( Locale.ConvertTextKey("TXT_KEY_CONFIRM_REVOKE_ECONOMIC_AID", cityStateName) );
		m_iPendingAction = kiRevokedEconomicAid;
		Controls.BullyConfirm:SetHide(false);
		Controls.BGBlock:SetHide(true);
	end
end
Controls.RevokeAidButton:RegisterCallback( Mouse.eLClick, OnRevokeAidButtonClicked );

----------------------------------------------------------------
-- Aid Point Spending submenu (Super Power V11)
----------------------------------------------------------------
-- Economic aid is terminated automatically on war with this city-state, so while at war the
-- banked aid points must not stay visible or spendable. They are kept, and become available
-- again once peace is restored.
local function IsAtWarWithMinorCiv()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	if (pActivePlayer == nil or g_iMinorCivTeamID < 0) then
		return false;
	end
	return Teams[pActivePlayer:GetTeam()]:IsAtWar(g_iMinorCivTeamID);
end

-- Refresh the banked aid-point total shown on the main menu button.
function RefreshAidPoints()
	local pPlayer = Players[g_iMinorCivID];
	local iActivePlayer = Game.GetActivePlayer();
	local iPoints = pPlayer:GetEconomicAidPoints(iActivePlayer);
	local bShow = (iPoints > 0 and not IsAtWarWithMinorCiv());
	Controls.AidSpendButton:SetHide(not bShow);
	if (bShow) then
		Controls.AidSpendLabel:SetText(Locale.Lookup("TXT_KEY_POP_CSTATE_AID_SPEND", iPoints));
		Controls.AidSpendButton:SetToolTipString(Locale.Lookup("TXT_KEY_POP_CSTATE_AID_SPEND_TT", iPoints));
	end
	return iPoints;
end

function OnAidSpendButtonClicked()
	if (IsAtWarWithMinorCiv()) then
		return;
	end
	Controls.ButtonStack:SetHide(true);
	Controls.AidSpendStack:SetHide(false);
	UpdateAidSpendChoices();
end
Controls.AidSpendButton:RegisterCallback( Mouse.eLClick, OnAidSpendButtonClicked );

function OnCloseAidSpend()
	Controls.AidSpendStack:SetHide(true);
	Controls.ButtonStack:SetHide(false);
	UpdateButtonStack();
end
Controls.ExitAidSpendButton:RegisterCallback( Mouse.eLClick, OnCloseAidSpend );

-- One aid-point action row: hidden when not applicable, warning-colored when unaffordable.
function SetupAidSpendButton(label, button, anim, hl, text, tt, bEnabled, bVisible)
	button:SetHide(not bVisible);
	anim:SetHide(not bEnabled);
	if (bVisible) then
		if (not bEnabled) then
			text = "[COLOR_WARNING_TEXT]" .. text .. "[ENDCOLOR]";
		end
		label:SetText(text);
		button:SetToolTipString(tt);
		SetButtonSize(label, button, anim, hl);
	end
end

local g_AidSpendManager = nil

local function GetAidSpendHandler(szType)
	local tHandlers = {
		["AID_POINT_ACTION_REROLL_QUESTS"] = OnRerollQuestClicked,
		["AID_POINT_ACTION_BULLY_GOLD"] = OnBullyAidClicked,
		["AID_POINT_ACTION_PENDING_GIFT_UNIT"] = OnGiftUnitAidClicked,
		["AID_POINT_ACTION_NEXT_GREAT_PERSON"] = OnNextGPClicked,
		["AID_POINT_ACTION_HASTEN_CONGRESS"] = OnHastenCongressClicked,
		["AID_POINT_ACTION_DENOUNCE"] = OnDenounceAidClicked,
		["AID_POINT_ACTION_PEACE"] = OnPeaceAidClicked,
		["AID_POINT_ACTION_PERMANENT_VOTE"] = OnPermanentVoteAidClicked,
		["AID_POINT_ACTION_EMERGENCY_PROPOSAL"] = OnEmergencyProposalAidClicked,
	}
	return tHandlers[szType]
end

local function SetupAidSpendInstance(instance, action, sText, sTT, bEnabled)
	if (not bEnabled) then
		sText = "[COLOR_WARNING_TEXT]" .. sText .. "[ENDCOLOR]"
	end
	instance.ActionLabel:SetText(sText)
	instance.ActionButton:SetToolTipString(sTT)
	instance.ActionButton:SetDisabled(not bEnabled)
	instance.ActionAnim:SetHide(not bEnabled)
	SetButtonSize(instance.ActionLabel, instance.ActionButton, instance.ActionAnim, instance.ActionHL)
	instance.ActionButton:RegisterCallback(Mouse.eLClick, function()
		local handler = GetAidSpendHandler(action.Type)
		if (handler ~= nil) then
			handler()
		end
	end)
end

local function GetAidSpendRow(action, pPlayer, pActivePlayer, iActivePlayer, iPoints, pLeague)
	local iCost = action.Cost or 0
	local sType = action.Type
	local sText = Locale.Lookup(action.TextTag) .. " (" .. iCost .. ")"
	local sTT = Locale.Lookup(action.HelpTag, iCost)
	local bVisible = (iCost > 0)
	local bEnabled = (iPoints >= iCost)

	if (sType == "AID_POINT_ACTION_BULLY_GOLD") then
		local iBullyCost = Game.GetBullyGoldAidPointCost(g_iMinorCivID, iActivePlayer)
		local iBullyGold = pPlayer:GetMinorCivBullyGoldAmount(iActivePlayer)
		local bCanBully = pPlayer:CanMajorBullyGold(iActivePlayer)
		sText = Locale.Lookup(action.TextTag, iBullyGold) .. " (" .. iBullyCost .. ")"
		local iSharePercent = Game.GetBullyTreasurySharePercent()
		if (iSharePercent > 0) then
			local iShare = math.floor(pPlayer:GetGold() * iSharePercent / 100)
			if (iShare > 0) then
				sText = sText .. Locale.Lookup("TXT_KEY_POPUP_MINOR_BULLY_TREASURY_SHARE", iShare)
			end
		end
		sTT = Locale.Lookup(action.HelpTag, iBullyCost)
		bVisible = (bCanBully and iBullyCost > 0)
		bEnabled = (iPoints >= iBullyCost)
	elseif (sType == "AID_POINT_ACTION_PENDING_GIFT_UNIT") then
		local bMilitaristic = (pPlayer:GetMinorCivTrait() == MinorCivTraitTypes.MINOR_CIV_TRAIT_MILITARISTIC)
		local ePending = pPlayer:GetPendingGiftUnit(iActivePlayer)
		if (ePending ~= nil and ePending >= 0 and GameInfo.Units[ePending] ~= nil) then
			sText = sText .. " - " .. Locale.Lookup(GameInfo.Units[ePending].Description)
		end
		bVisible = (bVisible and bMilitaristic)
	elseif (sType == "AID_POINT_ACTION_NEXT_GREAT_PERSON") then
		local bHasFinisher = pActivePlayer:HasPolicy(GameInfoTypes["POLICY_PATRONAGE_FINISHER"])
		local ePending = pActivePlayer:GetNextGreatPersonChoice()
		local bHasPending = (ePending ~= nil and ePending >= 0)
		if (bHasPending and GameInfo.Units[ePending] ~= nil) then
			sText = sText .. " - " .. Locale.Lookup(GameInfo.Units[ePending].Description)
		end
		bVisible = (bVisible and bHasFinisher)
		bEnabled = (bEnabled and not bHasPending)
	elseif (sType == "AID_POINT_ACTION_HASTEN_CONGRESS") then
		local iTurns = Game.GetAidPointHastenCongressTurns()
		bVisible = (bVisible and iTurns > 0 and pLeague ~= nil and not pLeague:IsInSession() and pLeague:GetTurnsUntilSession() > iTurns)
		sTT = Locale.Lookup(action.HelpTag, iCost, iTurns)
	elseif (sType == "AID_POINT_ACTION_DENOUNCE") then
		local bAny = false
		local iMinorTeam = pPlayer:GetTeam()
		for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
			if (i ~= iActivePlayer and Players[i]:IsAlive() and pActivePlayer:IsDenouncedPlayer(i)
				and Teams[iMinorTeam]:IsHasMet(Players[i]:GetTeam())
				and not Teams[iMinorTeam]:IsAtWar(Players[i]:GetTeam())
				-- Skip targets still on the (target, city-state) cooldown
				and Game.CanMinorCivDenounceWithAidPoints(iActivePlayer, g_iMinorCivID, i)) then
				bAny = true
				break
			end
		end
		bVisible = (bVisible and bAny)
	elseif (sType == "AID_POINT_ACTION_PEACE") then
		local bAny = false
		local iMinorTeam = pPlayer:GetTeam()
		local iActiveTeam = pActivePlayer:GetTeam()
		for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
			if (i ~= iActivePlayer and Players[i]:IsAlive()) then
				local iOtherTeam = Players[i]:GetTeam()
				if (Teams[iActiveTeam]:IsAtWar(iOtherTeam)
					and not Teams[iMinorTeam]:IsAtWar(iActiveTeam)
					and not Teams[iMinorTeam]:IsAtWar(iOtherTeam)) then
					bAny = true
					break
				end
			end
		end
		bVisible = (bVisible and bAny)
	elseif (sType == "AID_POINT_ACTION_PERMANENT_VOTE") then
		local bBought = Game.HasAidPointPermanentVote(iActivePlayer, g_iMinorCivID)
		-- Hidden during a League session: the running session's votes are already allocated
		bVisible = (bVisible and Game.CanBuyPermanentVoteWithAidPoints(iActivePlayer, g_iMinorCivID) and not bBought)
	elseif (sType == "AID_POINT_ACTION_EMERGENCY_PROPOSAL") then
		bVisible = (bVisible and pLeague ~= nil and Game.CanRequestEmergencyProposal(iActivePlayer))
	end

	return sText, sTT, bEnabled, bVisible
end

function UpdateAidSpendChoices()
	if (IsAtWarWithMinorCiv()) then
		-- War terminated the aid: no spend rows while at war.
		if (g_AidSpendManager ~= nil) then
			g_AidSpendManager:ResetInstances()
		end
		OnCloseAidSpend()
		return
	end

	local pPlayer = Players[g_iMinorCivID]
	local iActivePlayer = Game.GetActivePlayer()
	local pActivePlayer = Players[iActivePlayer]
	local iPoints = pPlayer:GetEconomicAidPoints(iActivePlayer)
	local pLeague = Game.GetActiveLeague()

	if (g_AidSpendManager == nil) then
		g_AidSpendManager = InstanceManager:new("AidSpendInstance", "ActionButton", Controls.AidSpendRows)
	end
	g_AidSpendManager:ResetInstances()

	local tActions = Game.GetAidPointActions(iActivePlayer)
	for _, action in ipairs(tActions) do
		if (action.InSpendList) then
			local sText, sTT, bEnabled, bVisible = GetAidSpendRow(action, pPlayer, pActivePlayer, iActivePlayer, iPoints, pLeague)
			if (bVisible) then
				local instance = g_AidSpendManager:GetInstance()
				SetupAidSpendInstance(instance, action, sText, sTT, bEnabled)
			end
		end
	end

	UpdateButtonStack()
	Controls.AidSpendRows:CalculateSize()
	Controls.AidSpendStack:CalculateSize()
	Controls.AidSpendStack:ReprocessAnchoring()
end

function OnRerollQuestClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local bSuccess = Game.SendAndExecuteLuaFunction("CvLuaGame::lDoMinorRerollQuestsFromMajor", iActivePlayer, g_iMinorCivID);
	if (bSuccess) then
		UpdateActiveQuests();
		RefreshAidPoints();
		OnCloseAidSpend();
	end
end

-- Bully gold paying with aid points (no influence loss, no diplomatic penalty)
function OnBullyAidClicked()
	local iActivePlayer = Game.GetActivePlayer();
	-- The gold amount is looked up inside the DLL from synced state. Passing a value computed here
	-- would make the broadcast arguments differ between clients whenever they are a moment apart,
	-- which breaks the dedup key and lets the call run (and the gold land) on more than one client.
	Game.SendAndExecuteLuaFunction("CvLuaGame::lDoMinorBullyGoldWithAidPointsFromMajor", iActivePlayer, g_iMinorCivID);
	RefreshAidPoints();
	OnCloseAidSpend();
end

-- Preselect the gifted military unit
function OnGiftUnitAidClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iCost = pActivePlayer:GetAidPointCost(AidPointActionTypes.AID_POINT_ACTION_PENDING_GIFT_UNIT);
	local unitContext = ContextPtr:LoadNewContext("InGame/Popups/AidPointChoicePopup");
	LuaEvents.AidPointChoicePopupOpen("unit", g_iMinorCivID, iCost);
	UIManager:QueuePopup( unitContext, PopupPriority.SocialPolicy );
	UIManager:DequeuePopup( ContextPtr );
end

-- Preselect the next gifted Great Person (aid points are charged to this city-state)
function OnNextGPClicked()
	-- The aid-point row is disabled while a pick is pending, so refuse here too: a second pick
	-- would overwrite the pending one and burn another 50 aid points with nothing to show for it.
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local ePendingGP = pActivePlayer:GetNextGreatPersonChoice();
	if (ePendingGP ~= nil and ePendingGP >= 0) then
		return;
	end

	local iCost = pActivePlayer:GetAidPointCost(AidPointActionTypes.AID_POINT_ACTION_NEXT_GREAT_PERSON);
	local gpContext = ContextPtr:LoadNewContext("InGame/Popups/AidPointChoicePopup");
	LuaEvents.AidPointChoicePopupOpen("greatperson", g_iMinorCivID, iCost);
	UIManager:QueuePopup( gpContext, PopupPriority.SocialPolicy );
	UIManager:DequeuePopup( ContextPtr );
end

-- Pull the next World Congress / United Nations session forward (the countdown is global, so
-- every player's session moves up - it is broadcast so all clients stay in sync)
function OnHastenCongressClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local bSuccess = Game.SendAndExecuteLuaFunction("CvLuaGame::lDoHastenCongressWithAidPointsFromMajor", iActivePlayer, g_iMinorCivID);
	if (bSuccess) then
		RefreshAidPoints();
		OnCloseAidSpend();
	end
end

-- Denounce a target the active player has already denounced, through this city-state
function OnDenounceAidClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local iCost = Players[iActivePlayer]:GetAidPointCostDenounce();
	local denounceContext = ContextPtr:LoadNewContext("InGame/Popups/AidPointChoicePopup");
	LuaEvents.AidPointChoicePopupOpen("denounce", g_iMinorCivID, iCost);
	UIManager:QueuePopup( denounceContext, PopupPriority.SocialPolicy );
	UIManager:DequeuePopup( ContextPtr );
end

-- Ask a neutral city-state to broker peace with a civ we are at war with
function OnPeaceAidClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iCost = pActivePlayer:GetAidPointCost(AidPointActionTypes.AID_POINT_ACTION_PEACE);
	local peaceContext = ContextPtr:LoadNewContext("InGame/Popups/AidPointChoicePopup");
	LuaEvents.AidPointChoicePopupOpen("peace", g_iMinorCivID, iCost);
	UIManager:QueuePopup( peaceContext, PopupPriority.SocialPolicy );
	UIManager:DequeuePopup( ContextPtr );
end

-- Buy one permanent World Congress vote at this city-state
function OnPermanentVoteAidClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local bSuccess = Game.SendAndExecuteLuaFunction("CvLuaGame::lDoBuyPermanentVoteWithAidPoints", iActivePlayer, g_iMinorCivID);
	if (bSuccess) then
		RefreshAidPoints();
		OnCloseAidSpend();
	end
end

-- Claim the single emergency proposal slot for the next session
function OnEmergencyProposalAidClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local bSuccess = Game.SendAndExecuteLuaFunction("CvLuaGame::lDoRequestEmergencyProposalWithAidPoints", iActivePlayer, g_iMinorCivID);
	if (bSuccess) then
		RefreshAidPoints();
		OnCloseAidSpend();
	end
end

----------------------------------------------------------------
-- Buyout
----------------------------------------------------------------
function OnBuyoutButtonClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local pMinor = Players[g_iMinorCivID];
	
	if (pMinor:CanMajorBuyout(iActivePlayer)) then
		UIManager:DequeuePopup( ContextPtr );
		Game.DoMinorBuyout(iActivePlayer, g_iMinorCivID);
	end
end
Controls.BuyoutButton:RegisterCallback( Mouse.eLClick, OnBuyoutButtonClicked );

----------------------------------------------------------------
-- Faith Belief Purchase (Wittenberg CS UA)
----------------------------------------------------------------
function OnBeliefPurchaseButtonClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iCost = Game.GetCityStateFaithBeliefPurchaseCost(g_iMinorCivID);
	if (iCost > 0 and pActivePlayer:GetFaith() >= iCost) then
		local religionID = pActivePlayer:GetReligionCreatedByPlayer();
		local religionName = "";
		if (religionID ~= -1) then
			religionName = Locale.Lookup(GameInfo.Religions[religionID].Description);
		end
		local beliefContext = ContextPtr:LoadNewContext("InGame/Popups/ChooseBeliefPopup");
		LuaEvents.CSUABeliefPopupOpen( g_iMinorCivID, iCost, religionName );
		UIManager:QueuePopup( beliefContext, PopupPriority.SocialPolicy );
		UIManager:DequeuePopup( ContextPtr );
	end
end
Controls.BeliefPurchaseButton:RegisterCallback( Mouse.eLClick, OnBeliefPurchaseButtonClicked );

----------------------------------------------------------------
-- Faith Pantheon Purchase (La Venta CS UA)
----------------------------------------------------------------
function OnPantheonPurchaseButtonClicked()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iCost = Game.GetCityStateFaithPantheonPurchaseCost(g_iMinorCivID);
	if (iCost > 0 and pActivePlayer:GetFaith() >= iCost) then
		local religionID = pActivePlayer:GetReligionCreatedByPlayer();
		local religionName = "";
		if (religionID ~= -1) then
			religionName = Locale.Lookup(GameInfo.Religions[religionID].Description);
		end
		local pantheonContext = ContextPtr:LoadNewContext("InGame/Popups/ChooseBeliefPopup");
		LuaEvents.CSUABeliefPopupOpen( g_iMinorCivID, iCost, religionName, "pantheon" );
		UIManager:QueuePopup( pantheonContext, PopupPriority.SocialPolicy );
		UIManager:DequeuePopup( ContextPtr );
	end
end
Controls.PantheonPurchaseButton:RegisterCallback( Mouse.eLClick, OnPantheonPurchaseButtonClicked );


----------------------------------------------------------------
-- War
----------------------------------------------------------------
function OnWarButtonClicked ()
	UI.AddPopup{ Type = ButtonPopupTypes.BUTTONPOPUP_DECLAREWARMOVE, Data1 = g_iMinorCivTeamID, Option1 = true};
end
Controls.WarButton:RegisterCallback( Mouse.eLClick, OnWarButtonClicked );

----------------------------------------------------------------
-- Peace
----------------------------------------------------------------
function OnPeaceButtonClicked ()
    
	Network.SendChangeWar(g_iMinorCivTeamID, false);
	m_iLastAction = kiMadePeace;
end
Controls.PeaceButton:RegisterCallback( Mouse.eLClick, OnPeaceButtonClicked );

----------------------------------------------------------------
-- Stop/Start Unit Spawning
----------------------------------------------------------------
function OnStopStartSpawning()
    local pPlayer = Players[g_iMinorCivID];
    local iActivePlayer = Game.GetActivePlayer();
	
	local bSpawningDisabled = pPlayer:IsMinorCivUnitSpawningDisabled(iActivePlayer);
	
	-- Update the text based on what state we're changing to
	local strSpawnText;
	if (bSpawningDisabled) then
		strSpawnText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_TURN_SPAWNING_OFF");
	else
		strSpawnText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_TURN_SPAWNING_ON");
	end
	
	Controls.NoUnitSpawningLabel:SetText(strSpawnText);
    
	Network.SendMinorNoUnitSpawning(g_iMinorCivID, not bSpawningDisabled);
end
Controls.NoUnitSpawningButton:RegisterCallback( Mouse.eLClick, OnStopStartSpawning );

function onBuyFood()
    local pPlayer = Players[g_iMinorCivID];
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];

	local pCapitalCity = pActivePlayer:GetCapitalCity();
	local iFood = pCapitalCity:GrowthThreshold() * iFoodGrowthRate / 100;
	local iGoldToPay = iFood * iFoodPrice;

	-- Broadcast the whole exchange (per-player cooldown, gold and food) so it runs in
	-- lock-step on every client. The authoritative DLL cooldown replaces the old
	-- client-local save/load that could be bypassed in multiplayer.
	pActivePlayer:SendAndExecuteLuaFunction("CvLuaPlayer::lTryBuyFoodFromVenice", iFood, iGoldToPay);
	Controls.VeniceBuyFoodButton:SetHide(true);

	if pActivePlayer:IsHuman() then
		local heading = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_VENICE_BUY_FOOD_NOTIFY_HEADING");
		local text = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_VENICE_BUY_FOOD_NOTIFY_TEXT", iFood);
		pActivePlayer:AddNotification(NotificationTypes.NOTIFICATION_CITY_GROWTH, heading, text, pCapitalCity:GetX(), pCapitalCity:GetY())
	end
end
Controls.VeniceBuyFoodButton:RegisterCallback(Mouse.eLClick, onBuyFood);

----------------------------------------------------------------
-- Open Give Submenu
----------------------------------------------------------------
function OnGiveButtonClicked ()
	Controls.GiveStack:SetHide(false);
	Controls.TakeStack:SetHide(true);
	Controls.ButtonStack:SetHide(true);
	PopulateGiftChoices();
end
Controls.GiveButton:RegisterCallback( Mouse.eLClick, OnGiveButtonClicked );

----------------------------------------------------------------
-- Open Take Submenu
----------------------------------------------------------------
function OnTakeButtonClicked ()
	Controls.GiveStack:SetHide(true);
	Controls.TakeStack:SetHide(false);
	Controls.ButtonStack:SetHide(true);
	PopulateTakeChoices();
end
Controls.TakeButton:RegisterCallback( Mouse.eLClick, OnTakeButtonClicked );

----------------------------------------------------------------
-- Close
----------------------------------------------------------------
function OnCloseButtonClicked ()
	UIManager:DequeuePopup( ContextPtr );
end
Controls.CloseButton:RegisterCallback( Mouse.eLClick, OnCloseButtonClicked );

----------------------------------------------------------------
-- Find On Map
----------------------------------------------------------------
function OnFindOnMapButtonClicked ()
	local pPlayer = Players[g_iMinorCivID];
	if (pPlayer) then
		local pCity = pPlayer:GetCapitalCity();
		if (pCity) then
			local pPlot = pCity:Plot();
			if (pPlot) then
				UI.LookAt(pPlot, 0);
			end
		end
	end
end
Controls.FindOnMapButton:RegisterCallback( Mouse.eLClick, OnFindOnMapButtonClicked );

-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- GIFT MENU
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
local iGoldGiftHuge = GameDefines["MINOR_GOLD_GIFT_HUGE"] or 5000;
local iGoldGiftLarge = GameDefines["MINOR_GOLD_GIFT_LARGE"];
local iGoldGiftMedium = GameDefines["MINOR_GOLD_GIFT_MEDIUM"];
local iGoldGiftSmall = GameDefines["MINOR_GOLD_GIFT_SMALL"];

-- Resolve the UA effect currently granting to iMajor from this city-state (ally takes priority over
-- friend). Returns the effect type string, or nil if the city-state grants nothing to iMajor.
local function ResolveCityStateUAEffect(iMinor, iMajor)
	if (GameInfo.CityStateUAs == nil) then
		return nil;
	end
	local pMinor = Players[iMinor];
	if (pMinor == nil or not pMinor:IsMinorCiv()) then
		return nil;
	end
	local kMinor = GameInfo.MinorCivilizations[pMinor:GetMinorCivType()];
	if (kMinor == nil or kMinor.UAType == nil or kMinor.UAType == "") then
		return nil;
	end
	local kUA = GameInfo.CityStateUAs[kMinor.UAType];
	if (kUA == nil) then
		return nil;
	end
	local sEffect = nil;
	if (pMinor:IsAllies(iMajor)) then
		sEffect = kUA.AllyEffectType;
	elseif (pMinor:IsFriends(iMajor)) then
		sEffect = kUA.FriendEffectType;
	end
	if (sEffect == nil or sEffect == "") then
		return nil;
	end
	return sEffect;
end

-- City-State UA gold-gift note: keyed to THIS city-state's UA effect (ally/friend), so it is shown only
-- on the panel of a city-state that actually grants one (e.g. Kathmandu faith refund, Monaco wager),
-- instead of keying off the active player's aggregated CSUA state. Returns the text, or nil if none.
local function GetCityStateUADonationTT(iMinor, iMajor)
	if (GameInfo.CityStateUAEffects == nil) then
		return nil;
	end
	local sEffect = ResolveCityStateUAEffect(iMinor, iMajor);
	if (sEffect == nil) then
		return nil;
	end
	local kEffect = GameInfo.CityStateUAEffects[sEffect];
	if (kEffect == nil or kEffect.GoldGiftTooltip == nil or kEffect.GoldGiftTooltip == "") then
		return nil;
	end
	return Locale.ConvertTextKey(kEffect.GoldGiftTooltip);
end

-- City-State UA gold-gift wager status (Monaco): tells whether this turn's first donation to THIS
-- city-state has been wagered and, if so, its result. Shown only for city-states whose UA effect
-- defines a GoldDonationGamble row. Returns the text, or nil if none.
local function GetCityStateUAGambleStatusTT(iMinor, iMajor)
	if (GameInfo.CityStateUAEffect_GoldDonationGamble == nil) then
		return nil;
	end
	local sEffect = ResolveCityStateUAEffect(iMinor, iMajor);
	if (sEffect == nil) then
		return nil;
	end
	local bHasGamble = false;
	for row in GameInfo.CityStateUAEffect_GoldDonationGamble() do
		if (row.EffectType == sEffect) then
			bHasGamble = true;
			break;
		end
	end
	if (not bHasGamble) then
		return nil;
	end
	local pMinor = Players[iMinor];
	if (not pMinor:GetMinorCivGoldGambleUsedThisTurn(iMajor)) then
		return Locale.ConvertTextKey("TXT_KEY_CSUA_GOLD_GAMBLE_NOT_PLACED");
	end
	local iMultiplier = pMinor:GetMinorCivGoldGambleLastMultiplier(iMajor);
	if (iMultiplier <= 0) then
		return Locale.ConvertTextKey("TXT_KEY_CSUA_GOLD_GAMBLE_NO_PAYOUT");
	end
	return Locale.ConvertTextKey("TXT_KEY_CSUA_GOLD_GAMBLE_REFUND", iMultiplier);
end

function PopulateGiftChoices()
	local pPlayer = Players[g_iMinorCivID];

	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];

	-- Permanent ally: gold/unit gifts yield no influence (DLL rejects them)
	local bPermanentAlly = (GetPermanentAlly(g_iMinorCivID) ~= -1);

	-- Diplomatic Overextension: displayed influence gain should match the actual (penalized) gain
	local iOverextensionRisePenalty = 0;
	if (pActivePlayer.GetDiplomaticOverextensionRisePenalty) then
		iOverextensionRisePenalty = pActivePlayer:GetDiplomaticOverextensionRisePenalty();
	end
	local function applyOverextension(iAmount)
		if (bPermanentAlly) then
			return 0;
		end
		if (iOverextensionRisePenalty ~= 0) then
			return math.floor(iAmount * (100 + iOverextensionRisePenalty) / 100);
		end
		return iAmount;
	end

	-- Small Gold
	local iNumGoldPlayerHas = pActivePlayer:GetGold();

	iGold = iGoldGiftSmall;
	iLowestGold = iGold;
	iFriendshipAmount = applyOverextension(pPlayer:GetFriendshipFromGoldGift(iActivePlayer, iGold));
	local buttonText = Locale.ConvertTextKey("TXT_KEY_POPUP_MINOR_GOLD_GIFT_AMOUNT", iGold, iFriendshipAmount);
	if (iNumGoldPlayerHas < iGold) then
		buttonText = "[COLOR_WARNING_TEXT]" .. buttonText .. "[ENDCOLOR]";
		Controls.SmallGiftAnim:SetHide(true);
	else
		Controls.SmallGiftAnim:SetHide(false);
	end
	Controls.SmallGift:SetText(buttonText);
	SetButtonSize(Controls.SmallGift, Controls.SmallGiftButton, Controls.SmallGiftAnim, Controls.SmallGiftButtonHL);
	
	-- Medium Gold
	iGold = iGoldGiftMedium;
	iFriendshipAmount = applyOverextension(pPlayer:GetFriendshipFromGoldGift(iActivePlayer, iGold));
	local buttonText = Locale.ConvertTextKey("TXT_KEY_POPUP_MINOR_GOLD_GIFT_AMOUNT", iGold, iFriendshipAmount);
	if (iNumGoldPlayerHas < iGold) then
		buttonText = "[COLOR_WARNING_TEXT]" .. buttonText .. "[ENDCOLOR]";
		Controls.MediumGiftAnim:SetHide(true);
	else
		Controls.MediumGiftAnim:SetHide(false);
	end
	Controls.MediumGift:SetText(buttonText);
	SetButtonSize(Controls.MediumGift, Controls.MediumGiftButton, Controls.MediumGiftAnim, Controls.MediumGiftButtonHL);
	
	-- Large Gold
	iGold = iGoldGiftLarge;
	iFriendshipAmount = applyOverextension(pPlayer:GetFriendshipFromGoldGift(iActivePlayer, iGold));
	local buttonText = Locale.ConvertTextKey("TXT_KEY_POPUP_MINOR_GOLD_GIFT_AMOUNT", iGold, iFriendshipAmount);
	if (iNumGoldPlayerHas < iGold) then
		buttonText = "[COLOR_WARNING_TEXT]" .. buttonText .. "[ENDCOLOR]";
		Controls.LargeGiftAnim:SetHide(true);
	else
		Controls.LargeGiftAnim:SetHide(false);
	end
	Controls.LargeGift:SetText(buttonText);
	SetButtonSize(Controls.LargeGift, Controls.LargeGiftButton, Controls.LargeGiftAnim, Controls.LargeGiftButtonHL);

	-- Huge Gold
	iGold = iGoldGiftHuge;
	iFriendshipAmount = applyOverextension(pPlayer:GetFriendshipFromGoldGift(iActivePlayer, iGold));
	local buttonText = Locale.ConvertTextKey("TXT_KEY_POPUP_MINOR_GOLD_GIFT_AMOUNT", iGold, iFriendshipAmount);
	if (iNumGoldPlayerHas < iGold) then
		buttonText = "[COLOR_WARNING_TEXT]" .. buttonText .. "[ENDCOLOR]";
		Controls.HugeGiftAnim:SetHide(true);
	else
		Controls.HugeGiftAnim:SetHide(false);
	end
	Controls.HugeGift:SetText(buttonText);
	SetButtonSize(Controls.HugeGift, Controls.HugeGiftButton, Controls.HugeGiftAnim, Controls.HugeGiftButtonHL);

	-- Faith Gifts (Gangtok CS UA: buy influence with faith at (gold price / divisor) faith, once per turn)
	local iFaithCostDivisor = pActivePlayer:GetCSUAFaithInfluencePurchaseCostDivisor();
	local bFaithGiftEnabled = (iFaithCostDivisor > 0);
	Controls.FaithGiftSeparator:SetHide(not bFaithGiftEnabled);
	local iFaithGiftRemaining = pActivePlayer:GetCSUAFaithInfluencePurchaseRemaining();
	local iFaithPlayerHas = pActivePlayer:GetFaith();

	local faithGiftButtons = {
		{ Button = Controls.FaithGiftSmallButton, Label = Controls.FaithGiftSmall, Anim = Controls.FaithGiftSmallAnim, HL = Controls.FaithGiftSmallButtonHL, Gold = iGoldGiftSmall },
		{ Button = Controls.FaithGiftMediumButton, Label = Controls.FaithGiftMedium, Anim = Controls.FaithGiftMediumAnim, HL = Controls.FaithGiftMediumButtonHL, Gold = iGoldGiftMedium },
		{ Button = Controls.FaithGiftLargeButton, Label = Controls.FaithGiftLarge, Anim = Controls.FaithGiftLargeAnim, HL = Controls.FaithGiftLargeButtonHL, Gold = iGoldGiftLarge },
		{ Button = Controls.FaithGiftHugeButton, Label = Controls.FaithGiftHuge, Anim = Controls.FaithGiftHugeAnim, HL = Controls.FaithGiftHugeButtonHL, Gold = iGoldGiftHuge },
	};

	for _, gift in ipairs(faithGiftButtons) do
		gift.Button:SetHide(not bFaithGiftEnabled);
		if bFaithGiftEnabled then
			local iFaithCost = math.floor(gift.Gold / iFaithCostDivisor);
			local iFriendship = applyOverextension(pPlayer:GetFriendshipFromGoldGift(iActivePlayer, gift.Gold));
			local sText = Locale.ConvertTextKey("TXT_KEY_POPUP_MINOR_FAITH_GIFT_AMOUNT", iFaithCost, iFriendship);
			if (iFaithGiftRemaining <= 0 or iFaithPlayerHas < iFaithCost) then
				sText = "[COLOR_WARNING_TEXT]" .. sText .. "[ENDCOLOR]";
				gift.Anim:SetHide(true);
			else
				gift.Anim:SetHide(false);
			end
			gift.Label:SetText(sText);
			SetButtonSize(gift.Label, gift.Button, gift.Anim, gift.HL);
		end
	end

	-- Unit
	local iInfluence = applyOverextension(pPlayer:GetFriendshipFromUnitGift(iActivePlayer, false, true));
	local iTravelTurns = GameDefines.MINOR_UNIT_GIFT_TRAVEL_TURNS;
	local buttonText = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_GIFT_UNIT", iInfluence);
	local tooltipText = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_GIFT_UNIT_TT", iTravelTurns, iInfluence);
	if (pPlayer:GetIncomingUnitCountdown(iActivePlayer) >= 0) then
		buttonText = "[COLOR_WARNING_TEXT]" .. buttonText .. "[ENDCOLOR]";
		Controls.UnitGiftAnim:SetHide(true);
		Controls.UnitGiftButton:ClearCallback( Mouse.eLClick );
	else
		Controls.UnitGiftAnim:SetHide(false);
		Controls.UnitGiftButton:RegisterCallback( Mouse.eLClick, OnGiftUnit );
	end
	Controls.UnitGift:SetText(buttonText);
	Controls.UnitGiftButton:SetToolTipString(tooltipText);
	SetButtonSize(Controls.UnitGift, Controls.UnitGiftButton, Controls.UnitGiftAnim, Controls.UnitGiftButtonHL);
	
	-- Tile Improvement
	-- Only allowed for allies
	iGold = pPlayer:GetGiftTileImprovementCost(iActivePlayer);
	local buttonText = Locale.ConvertTextKey("TXT_KEY_POPUP_MINOR_GIFT_TILE_IMPROVEMENT", iGold);
	if (not pPlayer:CanMajorGiftTileImprovement(iActivePlayer)) then
		buttonText = "[COLOR_WARNING_TEXT]" .. buttonText .. "[ENDCOLOR]";
		Controls.TileImprovementGiftAnim:SetHide(true);
	else
		Controls.TileImprovementGiftAnim:SetHide(false);
	end
	Controls.TileImprovementGift:SetText(buttonText);
	SetButtonSize(Controls.TileImprovementGift, Controls.TileImprovementGiftButton, Controls.TileImprovementGiftAnim, Controls.TileImprovementGiftButtonHL);
	
	-- Tooltip info
	local iFriendsAmount = GameDefines["FRIENDSHIP_THRESHOLD_FRIENDS"];
	local iAlliesAmount = Players[iActivePlayer]:GetMinorCivAlliesThreshold();
    local iFriendship = pPlayer:GetMinorCivFriendshipWithMajor(iActivePlayer);
	local strInfoTT = Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_GOLD_STATUS_TT", iFriendsAmount, iAlliesAmount, iFriendship);
	strInfoTT = strInfoTT .. "[NEWLINE][NEWLINE]";
	strInfoTT = strInfoTT .. Locale.ConvertTextKey("TXT_KEY_POP_CSTATE_GOLD_TT");
	local iPermanentAlly = GetPermanentAlly(g_iMinorCivID);
	if (iPermanentAlly ~= -1 and iPermanentAlly ~= iActivePlayer) then
		strInfoTT = strInfoTT .. "[NEWLINE][NEWLINE]";
		strInfoTT = strInfoTT .. Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERMANENT_ALLY_GIFT_WARNING", Players[iPermanentAlly]:GetCivilizationShortDescriptionKey());
	end
	-- City-State UA gold-gift note (Kathmandu refund, Monaco wager, ...): shown only for the city-state
	-- being viewed, not for every city-state while the active player happens to be allied with one.
	local sDonationTT = GetCityStateUADonationTT(g_iMinorCivID, iActivePlayer);
	if (sDonationTT ~= nil) then
		strInfoTT = strInfoTT .. "[NEWLINE][NEWLINE]";
		strInfoTT = strInfoTT .. sDonationTT;
	end
	-- Monaco wager: report this turn's first-donation outcome on this city-state's own panel.
	local sGambleTT = GetCityStateUAGambleStatusTT(g_iMinorCivID, iActivePlayer);
	if (sGambleTT ~= nil) then
		strInfoTT = strInfoTT .. "[NEWLINE][NEWLINE]";
		strInfoTT = strInfoTT .. sGambleTT;
	end
	Controls.SmallGiftButton:SetToolTipString(strInfoTT);
	Controls.MediumGiftButton:SetToolTipString(strInfoTT);
	Controls.LargeGiftButton:SetToolTipString(strInfoTT);
	Controls.HugeGiftButton:SetToolTipString(strInfoTT);
	
	UpdateButtonStack();
end

----------------------------------------------------------------
-- Gold Gifts
----------------------------------------------------------------
function OnSmallGold ()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iNumGoldPlayerHas = pActivePlayer:GetGold();
	
	if (iNumGoldPlayerHas >= iGoldGiftSmall) then
		Game.DoMinorGoldGift(g_iMinorCivID, iGoldGiftSmall);
		m_iLastAction = kiGiftedGold;
		OnCloseGive();
	end
end
Controls.SmallGiftButton:RegisterCallback( Mouse.eLClick, OnSmallGold );

function OnMediumGold ()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iNumGoldPlayerHas = pActivePlayer:GetGold();
	
	if (iNumGoldPlayerHas >= iGoldGiftMedium) then
		Game.DoMinorGoldGift(g_iMinorCivID, iGoldGiftMedium);
		m_iLastAction = kiGiftedGold;
		OnCloseGive();
	end
end
Controls.MediumGiftButton:RegisterCallback( Mouse.eLClick, OnMediumGold );

function OnBigGold ()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iNumGoldPlayerHas = pActivePlayer:GetGold();

	if (iNumGoldPlayerHas >= iGoldGiftLarge) then
		Game.DoMinorGoldGift(g_iMinorCivID, iGoldGiftLarge);
		m_iLastAction = kiGiftedGold;
		OnCloseGive();
	end
end
Controls.LargeGiftButton:RegisterCallback( Mouse.eLClick, OnBigGold );

function OnHugeGold ()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iNumGoldPlayerHas = pActivePlayer:GetGold();

	if (iNumGoldPlayerHas >= iGoldGiftHuge) then
		Game.DoMinorGoldGift(g_iMinorCivID, iGoldGiftHuge);
		m_iLastAction = kiGiftedGold;
		OnCloseGive();
	end
end
Controls.HugeGiftButton:RegisterCallback( Mouse.eLClick, OnHugeGold );

----------------------------------------------------------------
-- Faith Gifts (Gangtok CS UA)
----------------------------------------------------------------
function OnFaithGiftSmall ()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	if (pActivePlayer:GetCSUAFaithInfluencePurchaseRemaining() > 0) then
		local iFaithCost = math.floor(iGoldGiftSmall / pActivePlayer:GetCSUAFaithInfluencePurchaseCostDivisor());
		if (pActivePlayer:GetFaith() >= iFaithCost) then
			--Game.DoMinorFaithGift(g_iMinorCivID, iGoldGiftSmall);
			Game.SendAndExecuteLuaFunction("CvLuaGame::lDoMinorFaithGiftFromMajor", iActivePlayer, g_iMinorCivID, iGoldGiftSmall);
			OnCloseGive();
		end
	end
end
Controls.FaithGiftSmallButton:RegisterCallback( Mouse.eLClick, OnFaithGiftSmall );

function OnFaithGiftMedium ()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	if (pActivePlayer:GetCSUAFaithInfluencePurchaseRemaining() > 0) then
		local iFaithCost = math.floor(iGoldGiftMedium / pActivePlayer:GetCSUAFaithInfluencePurchaseCostDivisor());
		if (pActivePlayer:GetFaith() >= iFaithCost) then
			--Game.DoMinorFaithGift(g_iMinorCivID, iGoldGiftMedium);
			Game.SendAndExecuteLuaFunction("CvLuaGame::lDoMinorFaithGiftFromMajor", iActivePlayer, g_iMinorCivID, iGoldGiftMedium);
			OnCloseGive();
		end
	end
end
Controls.FaithGiftMediumButton:RegisterCallback( Mouse.eLClick, OnFaithGiftMedium );

function OnFaithGiftLarge ()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	if (pActivePlayer:GetCSUAFaithInfluencePurchaseRemaining() > 0) then
		local iFaithCost = math.floor(iGoldGiftLarge / pActivePlayer:GetCSUAFaithInfluencePurchaseCostDivisor());
		if (pActivePlayer:GetFaith() >= iFaithCost) then
			--Game.DoMinorFaithGift(g_iMinorCivID, iGoldGiftLarge);
			Game.SendAndExecuteLuaFunction("CvLuaGame::lDoMinorFaithGiftFromMajor", iActivePlayer, g_iMinorCivID, iGoldGiftLarge);
			OnCloseGive();
		end
	end
end
Controls.FaithGiftLargeButton:RegisterCallback( Mouse.eLClick, OnFaithGiftLarge );

function OnFaithGiftHuge ()
	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	if (pActivePlayer:GetCSUAFaithInfluencePurchaseRemaining() > 0) then
		local iFaithCost = math.floor(iGoldGiftHuge / pActivePlayer:GetCSUAFaithInfluencePurchaseCostDivisor());
		if (pActivePlayer:GetFaith() >= iFaithCost) then
			--Game.DoMinorFaithGift(g_iMinorCivID, iGoldGiftHuge);
			Game.SendAndExecuteLuaFunction("CvLuaGame::lDoMinorFaithGiftFromMajor", iActivePlayer, g_iMinorCivID, iGoldGiftHuge);
			OnCloseGive();
		end
	end
end
Controls.FaithGiftHugeButton:RegisterCallback( Mouse.eLClick, OnFaithGiftHuge );

----------------------------------------------------------------
-- Gift Unit
----------------------------------------------------------------
function OnGiftUnit()
    UIManager:DequeuePopup( ContextPtr );

	local interfaceModeSelection = InterfaceModeTypes.INTERFACEMODE_GIFT_UNIT;
	
	UI.SetInterfaceMode(interfaceModeSelection);
	UI.SetInterfaceModeValue(g_iMinorCivID);
end
Controls.UnitGiftButton:RegisterCallback( Mouse.eLClick, OnGiftUnit );

----------------------------------------------------------------
-- Gift Improvement
----------------------------------------------------------------
function OnGiftTileImprovement()
	local pMinor = Players[g_iMinorCivID];
	local iActivePlayer = Game.GetActivePlayer();
    
    if (pMinor:CanMajorGiftTileImprovement(iActivePlayer)) then
		UIManager:DequeuePopup( ContextPtr );

		local interfaceModeSelection = InterfaceModeTypes.INTERFACEMODE_GIFT_TILE_IMPROVEMENT;
		
		UI.SetInterfaceMode(interfaceModeSelection);
		UI.SetInterfaceModeValue(g_iMinorCivID);
	end
end
Controls.TileImprovementGiftButton:RegisterCallback( Mouse.eLClick, OnGiftTileImprovement );

----------------------------------------------------------------
-- Close Give Submenu
----------------------------------------------------------------
function OnCloseGive()
	Controls.GiveStack:SetHide(true);
	Controls.TakeStack:SetHide(true);
	Controls.ButtonStack:SetHide(false);
	UpdateButtonStack();
end
Controls.ExitGiveButton:RegisterCallback( Mouse.eLClick, OnCloseGive );

----------------------------------------------------------------
-- Influence Overview
----------------------------------------------------------------
function OnInfluenceButtonClicked()
	Controls.GiveStack:SetHide(true);
	Controls.TakeStack:SetHide(true);
	Controls.InfluenceStack:SetHide(false);
	Controls.ButtonStack:SetHide(true);
	PopulateInfluenceList();
	UpdateButtonStack();
end
Controls.InfluenceButton:RegisterCallback( Mouse.eLClick, OnInfluenceButtonClicked );

function OnCloseInfluence()
	Controls.InfluenceStack:SetHide(true);
	Controls.ButtonStack:SetHide(false);
	UpdateButtonStack();
end
Controls.ExitInfluenceButton:RegisterCallback( Mouse.eLClick, OnCloseInfluence );

function PopulateInfluenceList()
	local iMinor = g_iMinorCivID;
	local pMinor = Players[iMinor];
	local iActivePlayer = Game.GetActivePlayer();
	local iMinorTeam = pMinor:GetTeam();

	-- Collect influence of every major civ that has met this city-state
	local entries = {};
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[iPlayer];
		if (pPlayer:IsAlive() and Teams[iMinorTeam]:IsHasMet(pPlayer:GetTeam())) then
			local iInfluence = pMinor:GetMinorCivFriendshipWithMajor(iPlayer);
			table.insert(entries, { player = iPlayer, influence = iInfluence });
		end
	end

	-- Sort by influence descending (stable via player id tiebreak), keep top 5
	table.sort(entries, function(a, b)
		if (a.influence ~= b.influence) then return a.influence > b.influence; end
		return a.player < b.player;
	end);

	for i = 0, 4 do
		local row = Controls["InfluenceRow" .. i];
		local rowLabel = Controls["InfluenceRow" .. i .. "Label"];
		local entry = entries[i + 1];
		if (entry ~= nil) then
			local strColor = "";
			local strEnd = "";
			local strYou = "";
			if (entry.player == iActivePlayer) then
				strColor = "[COLOR_POSITIVE_TEXT]";
				strEnd = "[ENDCOLOR]";
				strYou = " (" .. Locale.ConvertTextKey("TXT_KEY_YOU") .. ")";
			end
			local strName = Locale.ConvertTextKey(Players[entry.player]:GetCivilizationShortDescriptionKey());

			-- Per-turn influence change (natural decay/recovery), with overextension rise penalty applied like the DLL
			local strRate = "";
			local iChange = pMinor:GetFriendshipChangePerTurnTimes100(entry.player) / 100;
			if (iChange > 0) then
				local pEntryPlayer = Players[entry.player];
				if (pEntryPlayer.GetDiplomaticOverextensionRisePenalty) then
					local iRise = pEntryPlayer:GetDiplomaticOverextensionRisePenalty();
					if (iRise ~= 0) then
						iChange = iChange * (100 + iRise) / 100;
					end
				end
			end
			if (iChange ~= 0) then
				strRate = string.format(" (%+.2f%s)", iChange, Locale.ConvertTextKey("TXT_KEY_TP_INFLUENCE_PER_TURN_SUFFIX"));
			end

			rowLabel:SetText(strColor .. strName .. strYou .. ": " .. entry.influence .. strRate .. strEnd);
			row:SetHide(false);
		else
			row:SetHide(true);
		end
	end
end

-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- TAKE MENU
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
local iBullyUnitMinimumPop = 4; --antonjs: todo: XML

function PopulateTakeChoices()	
	local pPlayer = Players[g_iMinorCivID];
	local iActivePlayer = Game.GetActivePlayer();
	local buttonText = "";
	local ttText = "";

	local iBullyGoldInfluenceLost = (GameDefines["MINOR_FRIENDSHIP_DROP_BULLY_GOLD_SUCCESS"] / 100) * -1; -- Since XML value is times 100 for fidelity, and negative
	local iBullyUnitInfluenceLost = (GameDefines["MINOR_FRIENDSHIP_DROP_BULLY_WORKER_SUCCESS"] / 100) * -1; -- Since XML value is times 100 for fidelity, and negative
	iBullyGoldInfluenceLost = pPlayer:GetMinorBullyInfluenceLoss(iActivePlayer, iBullyGoldInfluenceLost);
	iBullyUnitInfluenceLost = pPlayer:GetMinorBullyInfluenceLoss(iActivePlayer, iBullyUnitInfluenceLost);
	
	local iBullyGold = pPlayer:GetMinorCivBullyGoldAmount(iActivePlayer);
	-- Super Power V11: bullying gold also seizes a share of the city-state's own treasury
	local iTreasurySharePercent = Game.GetBullyTreasurySharePercent();
	local iTreasuryShare = 0;
	if (iTreasurySharePercent > 0) then
		iTreasuryShare = math.floor(pPlayer:GetGold() * iTreasurySharePercent / 100);
	end
	buttonText = Locale.Lookup("TXT_KEY_POPUP_MINOR_BULLY_GOLD_AMOUNT", iBullyGold, iBullyGoldInfluenceLost);
	if (iTreasuryShare > 0) then
		buttonText = buttonText .. Locale.Lookup("TXT_KEY_POPUP_MINOR_BULLY_TREASURY_SHARE", iTreasuryShare);
	end
	ttText = pPlayer:GetMajorBullyGoldDetails(iActivePlayer);
	if (not pPlayer:CanMajorBullyGold(iActivePlayer)) then
		buttonText = "[COLOR_WARNING_TEXT]" .. buttonText .. "[ENDCOLOR]";
		Controls.GoldTributeAnim:SetHide(true);
	else
		Controls.GoldTributeAnim:SetHide(false);
	end
	Controls.GoldTributeLabel:SetText(buttonText);
	Controls.GoldTributeButton:SetToolTipString(ttText);
	SetButtonSize(Controls.GoldTributeLabel, Controls.GoldTributeButton, Controls.GoldTributeAnim, Controls.GoldTributeButtonHL);
	
	local sBullyUnit = GameInfo.Units["UNIT_WORKER"].Description; --antonjs: todo: XML or fn
	buttonText = Locale.Lookup("TXT_KEY_POPUP_MINOR_BULLY_UNIT_AMOUNT", sBullyUnit, iBullyUnitInfluenceLost);
	ttText = pPlayer:GetMajorBullyUnitDetails(iActivePlayer);
	if (not pPlayer:CanMajorBullyUnit(iActivePlayer)) then
		buttonText = "[COLOR_WARNING_TEXT]" .. buttonText .. "[ENDCOLOR]";
		Controls.UnitTributeAnim:SetHide(true);
	else
		Controls.UnitTributeAnim:SetHide(false);
	end
	Controls.UnitTributeLabel:SetText(buttonText);
	Controls.UnitTributeButton:SetToolTipString(ttText);
	SetButtonSize(Controls.UnitTributeLabel, Controls.UnitTributeButton, Controls.UnitTributeAnim, Controls.UnitTributeButtonHL);
	
	UpdateButtonStack();
end

----------------------------------------------------------------
-- Bully confirmation
----------------------------------------------------------------
function OnBullyButtonClicked ()

	local listofProtectingCivs = {};
	for iPlayerLoop = 0, GameDefines.MAX_MAJOR_CIVS-1, 1 do
			
		pOtherPlayer = Players[iPlayerLoop];
			
		-- Don't test protection status with active player!
		if (iPlayerLoop ~= Game.GetActivePlayer()) then
			if (pOtherPlayer:IsAlive()) then
				if (pOtherPlayer:IsProtectingMinor(g_iMinorCivID)) then
					table.insert(listofProtectingCivs, Players[iPlayerLoop]:GetCivilizationShortDescriptionKey()); 
				end
			end
		end
	end
	
	local pMinor = Players[g_iMinorCivID];
	local cityStateName = Locale.Lookup(pMinor:GetCivilizationShortDescriptionKey());
	
	local bullyConfirmString = Locale.ConvertTextKey("TXT_KEY_CONFIRM_BULLY", cityStateName);
	local numProtectingCivs = #listofProtectingCivs;
	if(numProtectingCivs > 0) then
		if(numProtectingCivs == 1) then
			bullyConfirmString = Locale.ConvertTextKey("TXT_KEY_CONFIRM_BULLY_PROTECTED_CITY_STATE", cityStateName, listofProtectingCivs[1]);
		else
			local translatedCivs = {};
			for i,v in ipairs(listofProtectingCivs) do
				translatedCivs[i] = Locale.Lookup(v);
			end
		
			bullyConfirmString = Locale.ConvertTextKey("TXT_KEY_CONFIRM_BULLY_PROTECTED_CITY_STATE_MULTIPLE", cityStateName, table.concat(translatedCivs, ", "));
		end
	end
	
	Controls.BullyConfirmLabel:SetText( bullyConfirmString );
	Controls.BullyConfirm:SetHide(false);
	Controls.BGBlock:SetHide(true);
end

----------------------------------------------------------------
-- Take Gold
----------------------------------------------------------------
function OnGoldTributeButtonClicked()
	local pPlayer = Players[g_iMinorCivID];
	local iActivePlayer = Game.GetActivePlayer();
	
	if (pPlayer:CanMajorBullyGold(iActivePlayer)) then
		m_iPendingAction = kiBulliedGold;
		OnBullyButtonClicked();
		OnCloseTake();
	end
end
Controls.GoldTributeButton:RegisterCallback( Mouse.eLClick, OnGoldTributeButtonClicked );

----------------------------------------------------------------
-- Take Unit
----------------------------------------------------------------
function OnUnitTributeButtonClicked()
	local pPlayer = Players[g_iMinorCivID];
	local iActivePlayer = Game.GetActivePlayer();
	
	if (pPlayer:CanMajorBullyUnit(iActivePlayer)) then
		m_iPendingAction = kiBulliedUnit;
		OnBullyButtonClicked();
		OnCloseTake();
	end
end
Controls.UnitTributeButton:RegisterCallback( Mouse.eLClick, OnUnitTributeButtonClicked );

----------------------------------------------------------------
-- Close Take Submenu
----------------------------------------------------------------
function OnCloseTake()
	Controls.GiveStack:SetHide(true);
	Controls.TakeStack:SetHide(true);
	Controls.ButtonStack:SetHide(false);
	UpdateButtonStack();
end
Controls.ExitTakeButton:RegisterCallback( Mouse.eLClick, OnCloseTake );

-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- BULLY CONFIRMATION POPUP
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
function OnYesBully( )
	local iActivePlayer = Game.GetActivePlayer();
	if (m_iPendingAction == kiBulliedGold) then
		Game.DoMinorBullyGold(iActivePlayer, g_iMinorCivID);
		m_iPendingAction = kiNoAction;
		m_iLastAction = kiBulliedGold;
	elseif (m_iPendingAction == kiBulliedUnit) then
		Game.DoMinorBullyUnit(iActivePlayer, g_iMinorCivID);
		m_iPendingAction = kiNoAction;
		m_iLastAction = kiBulliedUnit;
	elseif (m_iPendingAction == kiRevokedEconomicAid) then
		Game.DoMinorEconomicAid(iActivePlayer, g_iMinorCivID, false);
		m_iPendingAction = kiNoAction;
		m_iLastAction = kiRevokedEconomicAid;
	else
		print("Scripting error - Selected Yes for bully confrirmation dialog, but invalid PendingAction type");
	end

	Controls.BullyConfirm:SetHide(true);
	Controls.BGBlock:SetHide(false);
    UIManager:DequeuePopup( ContextPtr );
end
Controls.YesBully:RegisterCallback( Mouse.eLClick, OnYesBully );

function OnNoBully( )
	Controls.BullyConfirm:SetHide(true);
	Controls.BGBlock:SetHide(false);
end
Controls.NoBully:RegisterCallback( Mouse.eLClick, OnNoBully );

-------------------------------------------------
-- 'Active' (local human) player has changed
-------------------------------------------------
Events.GameplaySetActivePlayer.Add(OnCloseButtonClicked);

-------------------------------------------------
-- Aid Point Spending choice result (Super Power V11)
-------------------------------------------------
-- Raised by AidPointChoicePopup once the player confirms a unit / Great Person choice.
LuaEvents.AidPointChoiceSelected.Add(function(mode, minorID, unitType)
	if (minorID ~= g_iMinorCivID) then
		return;
	end
	local iActivePlayer = Game.GetActivePlayer();
	if (mode == "unit") then
		Game.SendAndExecuteLuaFunction("CvLuaGame::lDoSetPendingGiftUnitFromMajor", iActivePlayer, minorID, unitType);
	elseif (mode == "greatperson") then
		Game.SendAndExecuteLuaFunction("CvLuaGame::lDoSetNextGreatPersonChoiceFromMajor", iActivePlayer, unitType, minorID);
	elseif (mode == "denounce") then
		Game.SendAndExecuteLuaFunction("CvLuaGame::lDoMinorCivDenounceWithAidPoints", iActivePlayer, minorID, unitType);
	elseif (mode == "peace") then
		Game.SendAndExecuteLuaFunction("CvLuaGame::lDoMinorCivPeaceWithAidPoints", iActivePlayer, minorID, unitType);
	end
end);