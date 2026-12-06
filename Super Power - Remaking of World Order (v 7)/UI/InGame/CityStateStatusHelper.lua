------------------------------------------------------
-- CityStateStatusHelper.lua (SP override)
------------------------------------------------------

include( "IconSupport" );

------------------------------------------------------
-- Global Constants
------------------------------------------------------
local kNegInfRange = math.abs( GameDefines["MINOR_FRIENDSHIP_AT_WAR"] - GameDefines["FRIENDSHIP_THRESHOLD_NEUTRAL"] );
local kPosBarRange = 81;
local kNegBarRange = 81;
local kBarIconAtlas = "CITY_STATE_INFLUENCE_METER_ICON_ATLAS";
local kBarIconNeutralIndex = 4;


------------------------------------------------------

local function GetPosInfRange(iMajor)
	local pMajor = Players[iMajor];
	if pMajor and pMajor.GetMinorCivAlliesThreshold then
		return math.abs(pMajor:GetMinorCivAlliesThreshold() - GameDefines["FRIENDSHIP_THRESHOLD_NEUTRAL"]);
	end
	return math.abs(GameDefines["FRIENDSHIP_THRESHOLD_ALLIES"] - GameDefines["FRIENDSHIP_THRESHOLD_NEUTRAL"]);
end

function GetCityStateUAHelpText(iMajor, iMinor)
	local pMinor = Players[iMinor];
	if pMinor == nil or not pMinor:IsMinorCiv() then
		return "";
	end
	if GameInfo.CityStateUAs == nil or GameInfo.CityStateUAEffects == nil then
		return "";
	end
	local minorCivInfo = GameInfo.MinorCivilizations[pMinor:GetMinorCivType()];
	if minorCivInfo == nil then
		return "";
	end
	local uaType = minorCivInfo.UAType;
	if uaType == nil or uaType == "" then
		return "";
	end
	local uaInfo = GameInfo.CityStateUAs[uaType];
	if uaInfo == nil then
		return "";
	end

	local strAllyHelp = "";
	local strFriendHelp = "";

	if uaInfo.AllyEffectType ~= nil and uaInfo.AllyEffectType ~= "" then
		local allyEffect = GameInfo.CityStateUAEffects[uaInfo.AllyEffectType];
		if allyEffect ~= nil and allyEffect.Help ~= nil and allyEffect.Help ~= "" then
			strAllyHelp = Locale.ConvertTextKey(allyEffect.Help);
		end
	end

	if uaInfo.FriendEffectType ~= nil and uaInfo.FriendEffectType ~= "" then
		local friendEffect = GameInfo.CityStateUAEffects[uaInfo.FriendEffectType];
		if friendEffect ~= nil and friendEffect.Help ~= nil and friendEffect.Help ~= "" then
			strFriendHelp = Locale.ConvertTextKey(friendEffect.Help);
		end
	end

	local pMajor = Players[iMajor];
	if pMajor ~= nil then
		if pMinor:IsAllies(iMajor) then
			strAllyHelp = "[COLOR_POSITIVE_TEXT]" .. strAllyHelp .. "[ENDCOLOR]";
		elseif pMinor:IsFriends(iMajor) then
			strFriendHelp = "[COLOR_POSITIVE_TEXT]" .. strFriendHelp .. "[ENDCOLOR]";
		end
	end

	local result = "";
	if strAllyHelp ~= "" then
		result = strAllyHelp;
	end
	if strFriendHelp ~= "" then
		if result ~= "" then
			result = result .. "[NEWLINE][NEWLINE]";
		end
		result = result .. strFriendHelp;
	end

	return result;
end

function GetCityStateStatusRow(iMajor, iMinor)
	local pMajor = Players[iMajor];
	local pMinor = Players[iMinor];

	if (pMajor == nil or pMinor == nil) then
		print("Lua error - invalid player index");
	end

	local iMajorTeam = pMajor:GetTeam();
	local iMinorTeam = pMinor:GetTeam();
	local pMajorTeam = Teams[iMajorTeam];
	local pMinorTeam = Teams[iMinorTeam];

	local iInf = pMinor:GetMinorCivFriendshipWithMajor(iMajor);
	local bWar = pMajorTeam:IsAtWar(iMinorTeam);
	local bCanBully = pMinor:CanMajorBullyGold(iMajor);
	local bAllies = pMinor:IsAllies(iMajor);

	-- War
	if (bWar) then
		return GameInfo.MinorCivTraits_Status["MINOR_FRIENDSHIP_STATUS_WAR"];
	end

	-- Negative INF
	if (iInf < GameDefines["FRIENDSHIP_THRESHOLD_NEUTRAL"]) then
		-- Able to bully?
		if (bCanBully) then
			return GameInfo.MinorCivTraits_Status["MINOR_FRIENDSHIP_STATUS_AFRAID"];
		else
			return GameInfo.MinorCivTraits_Status["MINOR_FRIENDSHIP_STATUS_ANGRY"];
		end
	-- Neutral
	elseif (iInf < GameDefines["FRIENDSHIP_THRESHOLD_FRIENDS"]) then
		return GameInfo.MinorCivTraits_Status["MINOR_FRIENDSHIP_STATUS_NEUTRAL"];
	-- Friends
	elseif (iInf < pMajor:GetMinorCivAlliesThreshold()) then
		return GameInfo.MinorCivTraits_Status["MINOR_FRIENDSHIP_STATUS_FRIENDS"];
	-- Friends, but high enough INF to be a potential ally
	elseif (not bAllies) then
		return GameInfo.MinorCivTraits_Status["MINOR_FRIENDSHIP_STATUS_FRIENDS"];
	-- Allies
	else
		return GameInfo.MinorCivTraits_Status["MINOR_FRIENDSHIP_STATUS_ALLIES"];
	end
end

function GetCityStateStatusType(iMajor, iMinor)
	local row = GetCityStateStatusRow(iMajor, iMinor);
	return row.Type;
end

function UpdateCityStateStatusBar(iMajor, iMinor, posBarCtrl, negBarCtrl, barMarkerCtrl)
	local pMajor = Players[iMajor];
	local pMinor = Players[iMinor];

	if (pMajor == nil or pMinor == nil) then
		print("Lua error - invalid player index");
	end

	local info = GetCityStateStatusRow(iMajor, iMinor);
	local iInf = pMinor:GetMinorCivFriendshipWithMajor(iMajor);

	if (info.PositiveStatusMeter ~= nil) then
		local posInfRange = GetPosInfRange(iMajor);
		local percentFull = math.abs(iInf) / posInfRange;
		local xOffset = math.min(percentFull * kPosBarRange, kPosBarRange);
		barMarkerCtrl:SetOffsetX(xOffset);
		posBarCtrl:SetTexture(info.PositiveStatusMeter);
		posBarCtrl:SetPercent(percentFull);
		posBarCtrl:SetHide(false);
	else
		posBarCtrl:SetHide(true);
	end

	if (info.NegativeStatusMeter ~= nil) then
		local percentFull = math.abs(iInf) / kNegInfRange;
		local xOffset = -1 * math.min(percentFull * kNegBarRange, kNegBarRange);
		barMarkerCtrl:SetOffsetX(xOffset);
		negBarCtrl:SetTexture(info.NegativeStatusMeter);
		negBarCtrl:SetPercent(percentFull);
		negBarCtrl:SetHide(false);
	else
		negBarCtrl:SetHide(true);
	end

	-- Bubble icon for meter
	local size = barMarkerCtrl:GetSize().x;
	-- Special case when INF = 0
	if (iInf == 0) then
		IconHookup(kBarIconNeutralIndex, size, kBarIconAtlas, barMarkerCtrl);
	elseif (info.StatusMeterIconAtlasIndex ~= nil) then
		IconHookup(info.StatusMeterIconAtlasIndex, size, kBarIconAtlas, barMarkerCtrl);
	end
end

function UpdateCityStateStatusIconBG(iMajor, iMinor, iconBGCtrl)
	local info = GetCityStateStatusRow(iMajor, iMinor);

	if (info.StatusIcon ~= nil) then
		iconBGCtrl:SetTexture(info.StatusIcon);
	end
end

function UpdateCityStateStatusUI(iMajor, iMinor, posBarCtrl, negBarCtrl, barMarkerCtrl, iconBGCtrl)
	UpdateCityStateStatusBar(iMajor, iMinor, posBarCtrl, negBarCtrl, barMarkerCtrl);
	UpdateCityStateStatusIconBG(iMajor, iMinor, iconBGCtrl);
end

function GetCityStateStatusText(iMajor, iMinor)
	local pMajor = Players[iMajor];
	local pMinor = Players[iMinor];

	if (pMajor == nil or pMinor == nil) then
		print("Lua error - invalid player index");
	end

	local iMajorTeam = pMajor:GetTeam();
	local iMinorTeam = pMinor:GetTeam();
	local pMajorTeam = Teams[iMajorTeam];
	local pMinorTeam = Teams[iMinorTeam];

	local bWar = pMajorTeam:IsAtWar(iMinorTeam);
	local bCanBully = pMinor:CanMajorBullyGold(iMajor);

	-- Status
	local strStatusText = "";

	if (pMinor:IsAllies(iMajor)) then		-- Allies
		strStatusText = Locale.ConvertTextKey("TXT_KEY_ALLIES");
		strStatusText = "[COLOR_POSITIVE_TEXT]" .. strStatusText .. "[ENDCOLOR]";

	elseif (pMinor:IsFriends(iMajor)) then		-- Friends
		strStatusText = Locale.ConvertTextKey("TXT_KEY_FRIENDS");
		strStatusText = "[COLOR_POSITIVE_TEXT]" .. strStatusText .. "[ENDCOLOR]";

	elseif (pMinor:IsMinorPermanentWar(iActiveTeam)) then		-- Permanent War
		strStatusText = Locale.ConvertTextKey("TXT_KEY_PERMANENT_WAR");
		strStatusText = "[COLOR_NEGATIVE_TEXT]" .. strStatusText .. "[ENDCOLOR]";

	elseif (pMinor:IsPeaceBlocked(iActiveTeam)) then		-- Peace blocked by being at war with ally
		strStatusText = Locale.ConvertTextKey("TXT_KEY_PEACE_BLOCKED");
		strStatusText = "[COLOR_NEGATIVE_TEXT]" .. strStatusText .. "[ENDCOLOR]";

	elseif (bWar) then		-- War
		strStatusText = Locale.ConvertTextKey("TXT_KEY_WAR");
		strStatusText = "[COLOR_NEGATIVE_TEXT]" .. strStatusText .. "[ENDCOLOR]";

	elseif (pMinor:GetMinorCivFriendshipWithMajor(iMajor) < GameDefines["FRIENDSHIP_THRESHOLD_NEUTRAL"]) then
		-- Afraid
		if (bCanBully) then
			strStatusText = Locale.ConvertTextKey("TXT_KEY_AFRAID");
		-- Angry
		else
			strStatusText = Locale.ConvertTextKey("TXT_KEY_ANGRY");
		end
		strStatusText = "[COLOR_NEGATIVE_TEXT]" .. strStatusText .. "[ENDCOLOR]";

	else		-- Neutral
		strStatusText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_NEUTRAL");
		strStatusText = "[COLOR_POSITIVE_TEXT]" .. strStatusText .. "[ENDCOLOR]";
	end

	return strStatusText;
end

function GetCityStateStatusToolTip(iMajor, iMinor, bFullInfo)
	local pMajor = Players[iMajor];
	local pMinor = Players[iMinor];

	if (pMajor == nil or pMinor == nil) then
		print("Lua error - invalid player index");
	end

	local iMajorTeam = pMajor:GetTeam();
	local iMinorTeam = pMinor:GetTeam();
	local pMajorTeam = Teams[iMajorTeam];
	local pMinorTeam = Teams[iMinorTeam];

	local bWar = pMajorTeam:IsAtWar(iMinorTeam);
	local bCanBully = pMinor:CanMajorBullyGold(iMajor);

	local strShortDescKey = pMinor:GetCivilizationShortDescriptionKey();
	local iInfluence = pMinor:GetMinorCivFriendshipWithMajor(iMajor);
	local iInfluenceChangeThisTurn = pMinor:GetFriendshipChangePerTurnTimes100(iMajor) / 100;
	if (iInfluenceChangeThisTurn > 0 and pMajor.GetDiplomaticOverextensionRisePenalty) then
		local iRisePenalty = pMajor:GetDiplomaticOverextensionRisePenalty();
		if (iRisePenalty ~= 0) then
			iInfluenceChangeThisTurn = iInfluenceChangeThisTurn * (100 + iRisePenalty) / 100;
		end
	end
	local iInfluenceAnchor = pMinor:GetMinorCivFriendshipAnchorWithMajor(iMajor);

	local iAlliesThreshold = pMajor:GetMinorCivAlliesThreshold();

	local strUAHelp = GetCityStateUAHelpText(iMajor, iMinor);

	local strStatusTT = "";

	-- Status and Influence
	if (pMinor:IsAllies(iMajor)) then		-- Allies
		strStatusTT = Locale.ConvertTextKey("TXT_KEY_DIPLO_STATUS_TT", Locale.ConvertTextKey(strShortDescKey), Locale.ConvertTextKey("TXT_KEY_ALLIES"),
										  iInfluence,
										  iAlliesThreshold);

		local strTempTT = Locale.ConvertTextKey("TXT_KEY_ALLIES_CSTATE_TT", strShortDescKey);

		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]" .. strTempTT;

	elseif (pMinor:IsFriends(iMajor)) then		-- Friends
		strStatusTT = Locale.ConvertTextKey("TXT_KEY_DIPLO_STATUS_TT", Locale.ConvertTextKey(strShortDescKey), Locale.ConvertTextKey("TXT_KEY_FRIENDS"),
										    iInfluence,
										    iAlliesThreshold);

		local strTempTT = Locale.ConvertTextKey("TXT_KEY_FRIENDS_CSTATE_TT", strShortDescKey, iAlliesThreshold);

		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]" .. strTempTT;

	elseif (pMinor:IsMinorPermanentWar(iActiveTeam)) then		-- Permanent War
		strStatusTT = Locale.ConvertTextKey("TXT_KEY_DIPLO_STATUS_TT", Locale.ConvertTextKey(strShortDescKey), Locale.ConvertTextKey("TXT_KEY_ANGRY"),
										    iInfluence, GameDefines["MINOR_FRIENDSHIP_AT_WAR"]);

		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_PERMANENT_WAR_CSTATE_TT", strShortDescKey);

	elseif (pMinor:IsPeaceBlocked(iActiveTeam)) then		-- Peace blocked by being at war with ally
		strStatusTT = Locale.ConvertTextKey("TXT_KEY_DIPLO_STATUS_TT", Locale.ConvertTextKey(strShortDescKey), Locale.ConvertTextKey("TXT_KEY_ANGRY"),
										    iInfluence, GameDefines["MINOR_FRIENDSHIP_AT_WAR"]);

		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_PEACE_BLOCKED_CSTATE_TT", strShortDescKey);

	elseif (bWar) then		-- War
		strStatusTT = Locale.ConvertTextKey("TXT_KEY_DIPLO_STATUS_TT", Locale.ConvertTextKey(strShortDescKey), Locale.ConvertTextKey("TXT_KEY_ANGRY"),
										    iInfluence, GameDefines["MINOR_FRIENDSHIP_AT_WAR"]);

		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]" ..Locale.ConvertTextKey("TXT_KEY_WAR_CSTATE_TT", strShortDescKey);

	elseif (iInfluence < GameDefines["FRIENDSHIP_THRESHOLD_NEUTRAL"]) then
		-- Afraid
		if (bCanBully) then
			strStatusTT = Locale.ConvertTextKey("TXT_KEY_DIPLO_STATUS_TT", Locale.ConvertTextKey(strShortDescKey), Locale.ConvertTextKey("TXT_KEY_AFRAID"),
										    iInfluence, GameDefines["MINOR_FRIENDSHIP_AT_WAR"]);
		-- Angry
		else
			strStatusTT = Locale.ConvertTextKey("TXT_KEY_DIPLO_STATUS_TT", Locale.ConvertTextKey(strShortDescKey), Locale.ConvertTextKey("TXT_KEY_ANGRY"),
										    iInfluence, GameDefines["MINOR_FRIENDSHIP_AT_WAR"]);
		end

		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_ANGRY_CSTATE_TT", strShortDescKey);

	else		-- Neutral
		strStatusTT = Locale.ConvertTextKey("TXT_KEY_DIPLO_STATUS_TT", Locale.ConvertTextKey(strShortDescKey), Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERSONALITY_NEUTRAL"),
										    iInfluence - GameDefines["FRIENDSHIP_THRESHOLD_NEUTRAL"],
											GameDefines["FRIENDSHIP_THRESHOLD_FRIENDS"] - GameDefines["FRIENDSHIP_THRESHOLD_NEUTRAL"]);

		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_NEUTRAL_CSTATE_TT", strShortDescKey);
	end

	if (strUAHelp ~= "") then
		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]" .. strUAHelp;
	end

	-- Influence change
	if (iInfluence ~= iInfluenceAnchor) then
		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
		strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_INFLUENCE_RATE", iInfluenceChangeThisTurn, iInfluenceAnchor);
	end

	-- Bullying
	if (bCanBully) then
		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
		strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_CAN_BULLY");
	else
		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
		strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_CANNOT_BULLY");
	end

	if (bFullInfo) then
		-- Open Borders
		if (pMinor:IsPlayerHasOpenBorders(iMajor)) then

			strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";

			if (pMinor:IsPlayerHasOpenBordersAutomatically(iMajor)) then
				strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_OPEN_BORDERS_TRAIT");
			else
				strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_OPEN_BORDERS_FRIENDS");
			end
		end

		-- Friendship bonuses
		local iCultureBonus = pMinor:GetMinorCivCurrentCultureBonus(iMajor);
		if (iCultureBonus ~= 0) then
			strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
			strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_CULTURE_BONUS", iCultureBonus);
		end

		local iCapitalFoodBonus = pMinor:GetCurrentCapitalFoodBonus(iMajor) / 100;
		local iOtherCityFoodBonus = pMinor:GetCurrentOtherCityFoodBonus(iMajor) / 100;
		if (iCapitalFoodBonus ~= 0 or iOtherCityFoodBonus ~= 0) then
			strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
			strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_FOOD_BONUS", iCapitalFoodBonus, iOtherCityFoodBonus);
		end

		local iCurrentSpawnEstimate = pMinor:GetCurrentSpawnEstimate(iMajor);
		if (iCurrentSpawnEstimate ~= 0) then
			strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
			strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_MILITARY_BONUS", iCurrentSpawnEstimate);
		end

		local iScienceBonus = pMinor:GetCurrentScienceFriendshipBonusTimes100(iMajor);
		if (iScienceBonus ~= 0) then
			strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
			strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_SCIENCE_BONUS", iScienceBonus / 100);
		end

		local iHappinessBonus = pMinor:GetMinorCivCurrentHappinessBonus(iMajor);
		if (iHappinessBonus ~= 0) then
			strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
			strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_HAPPINESS_BONUS", iHappinessBonus);
		end

		local iFaithBonus = pMinor:GetMinorCivCurrentFaithBonus(iMajor);
		if (iFaithBonus ~= 0) then
			strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
			strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_FAITH_BONUS", iFaithBonus);
		end

		-- Resources
		local strExportedResourceText = "";

		local iAmount;

		for pResource in GameInfo.Resources() do
			iResourceLoop = pResource.ID;

			iAmount = pMinor:GetResourceExport(iResourceLoop);

			if (iAmount > 0) then

				local pResource = GameInfo.Resources[iResourceLoop];

				if (Game.GetResourceUsageType(iResourceLoop) ~= ResourceUsageTypes.RESOURCEUSAGE_BONUS) then
					strExportedResourceText = strExportedResourceText .. pResource.IconString .. " [COLOR_POSITIVE_TEXT]" .. Locale.ConvertTextKey(pResource.Description) .. " (" .. iAmount .. ") [ENDCOLOR]";
				end
			end
		end

		if (strExportedResourceText ~= "") then
			if (pMinor:IsAllies(iMajor)) then
				strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
				strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_CSTATE_RESOURCES_RECEIVED", strExportedResourceText);
			end
		end
	end

	-- Diplomatic Prestige (SP)
	local pMajorPlayer = Players[iMajor];
	if (pMajorPlayer ~= nil) then
		local iAllies = pMajorPlayer:GetNumCityStateAllies();
		local iPrestige = pMajorPlayer:GetDiplomaticPrestige();
		local bOverextended = pMajorPlayer:GetDiplomaticOverextensionCount() > 0;

		local strPrestigeStatus;
		if (bOverextended) then
			strPrestigeStatus = "[COLOR_NEGATIVE_TEXT]" .. Locale.ConvertTextKey("TXT_KEY_SP_DIPLO_PRESTIGE_OVEREXTENDED") .. "[ENDCOLOR]";
		else
			strPrestigeStatus = "[COLOR_POSITIVE_TEXT]" .. Locale.ConvertTextKey("TXT_KEY_SP_DIPLO_PRESTIGE_OK") .. "[ENDCOLOR]";
		end

		strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
		strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_SP_DIPLO_PRESTIGE", iAllies, iPrestige, strPrestigeStatus);

		if (bOverextended) then
			local iDecay = pMajorPlayer:GetDiplomaticOverextensionDecayPenalty();
			local iRise = pMajorPlayer:GetDiplomaticOverextensionRisePenalty();
			local iUnhappiness = pMajorPlayer:GetDiplomaticOverextensionUnhappinessPercent();
			strStatusTT = strStatusTT .. "[NEWLINE][NEWLINE]";
			strStatusTT = strStatusTT .. Locale.ConvertTextKey("TXT_KEY_SP_DIPLO_OVEREXTENSION_PENALTY", iDecay, iRise, iUnhappiness);
		end
	end

	return strStatusTT;
end

function GetPermanentAlly(iMinor)
	-- Returns the PlayerTypes of the city-state's permanent ally, or -1 if none
	local pMinor = Players[iMinor];
	if (pMinor == nil) then
		return -1;
	end
	for iPlayerLoop = 0, GameDefines.MAX_MAJOR_CIVS - 1, 1 do
		local pOther = Players[iPlayerLoop];
		if (pOther ~= nil and pOther:IsAlive() and pOther:IsPermanentAlly(iMinor)) then
			return iPlayerLoop;
		end
	end
	return -1;
end

function GetAllyText(iActivePlayer, iMinor)
	local sText = "";

	local pActivePlayer = Players[iActivePlayer];
	local pMinor = Players[iMinor];
	if (pActivePlayer ~= nil and pMinor ~= nil) then
		local iAlly = pMinor:GetAlly();
		-- Has an ally
		if (iAlly ~= nil and iAlly ~= -1) then
			-- Not us
			if (iAlly ~= iActivePlayer) then
				-- Someone we know
				if (Teams[pActivePlayer:GetTeam()]:IsHasMet(Players[iAlly]:GetTeam())) then
					sText = "[COLOR_POSITIVE_TEXT]" .. Locale.ConvertTextKey(Players[iAlly]:GetCivilizationShortDescriptionKey()) .. "[ENDCOLOR]";
				-- Someone we haven't met
				else
					sText = "?";
				end
			-- Us
			else
				sText = "[COLOR_POSITIVE_TEXT]" .. Locale.ConvertTextKey("TXT_KEY_YOU") .. "[ENDCOLOR]";
			end
		-- No ally
		else
			sText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_NOBODY");
		end
	end

	-- Mark permanent ally with a suffix
	local iPermanentAlly = GetPermanentAlly(iMinor);
	if (iPermanentAlly ~= -1) then
		sText = sText .. Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERMANENT_ALLY_SUFFIX");
	end
	return sText;
end

function GetAllyToolTip(iActivePlayer, iMinor)
	local sToolTip = "";

	local pActivePlayer = Players[iActivePlayer];
	local pMinor = Players[iMinor];
	if (pActivePlayer ~= nil and pMinor ~= nil) then
		-- Permanent ally: cannot be displaced by influence
		local iPermanentAlly = GetPermanentAlly(iMinor);
		if (iPermanentAlly ~= -1) then
			if (iPermanentAlly == iActivePlayer) then
				return Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERMANENT_ALLY_SELF_TT");
			else
				return Locale.ConvertTextKey("TXT_KEY_CITY_STATE_PERMANENT_ALLY_TT", Players[iPermanentAlly]:GetCivilizationShortDescriptionKey());
			end
		end
		local iActivePlayerInf = pMinor:GetMinorCivFriendshipWithMajor(iActivePlayer);
		local iAlly = pMinor:GetAlly();
		-- Has an ally
		if (iAlly ~= nil and iAlly ~= -1) then
			local iAllyInf = pMinor:GetMinorCivFriendshipWithMajor(iAlly);
			-- Not us
			if (iAlly ~= iActivePlayer) then
				-- Someone we know
				if (Teams[pActivePlayer:GetTeam()]:IsHasMet(Players[iAlly]:GetTeam())) then
					local iInfUntilAllied = iAllyInf - iActivePlayerInf + 1; -- needs to pass up the current ally, not just match
					sToolTip = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_ALLY_TT", Players[iAlly]:GetCivilizationShortDescriptionKey(), iInfUntilAllied);
				-- Someone we haven't met
				else
					local iInfUntilAllied = iAllyInf - iActivePlayerInf + 1; -- needs to pass up the current ally, not just match
					sToolTip = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_ALLY_UNKNOWN_TT", iInfUntilAllied);
				end
			-- Us
			else
				sToolTip = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_ALLY_ACTIVE_PLAYER_TT");
			end
		-- No ally
		else
			local iAlliesThreshold = pActivePlayer:GetMinorCivAlliesThreshold();
			local iInfUntilAllied = iAlliesThreshold - iActivePlayerInf;
			sToolTip = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_ALLY_NOBODY_TT", iInfUntilAllied);
		end
	end

	return sToolTip;
end

-- =====================================================================
-- City-state quests: icons/tooltips are fully driven by the Quests table
--   The Icon/Tooltip columns support three forms:
--     [ICON_XXX]   -> used directly as the glyph
--     TXT_KEY_...  -> text key; dynamic args come from tQuestTooltipArgs
--     function name -> call the hook in tQuestIconHooks / tQuestTooltipHooks
-- =====================================================================

local tQuestIconHooks = {};
local tQuestTooltipHooks = {};
local tQuestTooltipArgs = {};
local tQuestOrderCache = nil;

-- Fetch a quest row by database row ID
local function GetQuestRow(eType)
	if GameInfo.Quests == nil then
		return nil;
	end
	return GameInfo.Quests[eType];
end

-- Display order: Priority ascending, then ID; result is cached
local function GetQuestDisplayList()
	if tQuestOrderCache == nil then
		local tList = {};
		if GameInfo.Quests ~= nil then
			for row in GameInfo.Quests() do
				table.insert(tList, row);
			end
		end
		table.sort(tList, function(a, b)
			local iPriorityA = a.Priority or 100;
			local iPriorityB = b.Priority or 100;
			if iPriorityA ~= iPriorityB then
				return iPriorityA < iPriorityB;
			end
			return (a.ID or 0) < (b.ID or 0);
		end);
		tQuestOrderCache = tList;
	end
	return tQuestOrderCache;
end

-- Icon: read the Icon column
function GetQuestIconText(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local row = GetQuestRow(eType);
	if row == nil or row.Icon == nil or row.Icon == "" then
		return "[ICON_BULLET]";
	end

	local s = row.Icon;
	if string.sub(s, 1, 1) == "[" then
		return s;
	end

	local fHook = tQuestIconHooks[s];
	if fHook ~= nil then
		return fHook(eType, iMajor, iMinor, iQuestData1, iQuestData2);
	end

	print("SP quest: unknown icon entry '" .. tostring(s) .. "' for " .. tostring(row.Type));
	return "[ICON_BULLET]";
end

-- Tooltip: read the Tooltip column
function GetQuestTooltipText(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local row = GetQuestRow(eType);
	if row == nil then
		return "";
	end

	-- Contests: standings and scores come from the generic flow
	if row.Contest ~= nil and row.Contest ~= 0 and row.Contest ~= false then
		return GetContestQuestTooltip(eType, iMajor, iMinor, iQuestData1, iQuestData2);
	end

	local s = row.Tooltip;
	if s == nil or s == "" then
		return "";
	end

	if string.sub(s, 1, 4) == "TXT_" then
		local fArgs = tQuestTooltipArgs[row.Type];
		if fArgs ~= nil then
			local tArgs = fArgs(eType, iMajor, iMinor, iQuestData1, iQuestData2);
			if tArgs == nil then
				return "";
			end
			return Locale.Lookup(s, unpack(tArgs));
		end
		return Locale.Lookup(s);
	end

	local fHook = tQuestTooltipHooks[s];
	if fHook ~= nil then
		return fHook(eType, iMajor, iMinor, iQuestData1, iQuestData2);
	end

	print("SP quest: unknown tooltip entry '" .. tostring(s) .. "' for " .. tostring(row.Type));
	return "";
end

function GetActiveQuestText(iMajor, iMinor)
	local pMinor = Players[iMinor];
	local sIconText = "";
	local iNumQuests = 0;

	if pMinor == nil then
		return Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_NONE");
	end

	for _, row in ipairs(GetQuestDisplayList()) do
		local eType = row.ID or GameInfoTypes[row.Type];
		if eType ~= nil and pMinor:IsMinorCivDisplayedQuestForPlayer(iMajor, eType) then
			iNumQuests = iNumQuests + 1;
			local iQuestData1 = pMinor:GetQuestData1(iMajor, eType);
			local iQuestData2 = pMinor:GetQuestData2(iMajor, eType);
			sIconText = sIconText .. GetQuestIconText(eType, iMajor, iMinor, iQuestData1, iQuestData2);
		end
	end

	-- Threatening Barbarians event
	if pMinor:IsThreateningBarbariansEventActiveForPlayer(iMajor) then
		iNumQuests = iNumQuests + 1;
		sIconText = sIconText .. "[ICON_RAZING]";
	end

	-- Proxy War event
	if pMinor:IsProxyWarActiveForMajor(iMajor) then
		iNumQuests = iNumQuests + 1;
		sIconText = sIconText .. "[ICON_RESISTANCE]";
	end

	if iNumQuests <= 0 then
		sIconText = Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_NONE");
	end

	return sIconText;
end

function GetActiveQuestToolTip(iMajor, iMinor)
	local iMajor = Game.GetActivePlayer();
	local pMinor = Players[iMinor];
	local sToolTipText = "";
	local iNumQuests = 0;

	if pMinor == nil then
		return Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_NONE_FORMAL");
	end

	for _, row in ipairs(GetQuestDisplayList()) do
		local eType = row.ID or GameInfoTypes[row.Type];
		if eType ~= nil and pMinor:IsMinorCivDisplayedQuestForPlayer(iMajor, eType) then
			iNumQuests = iNumQuests + 1;

			if sToolTipText ~= "" then
				sToolTipText = sToolTipText .. "[NEWLINE]";
			end

			local iQuestData1 = pMinor:GetQuestData1(iMajor, eType);
			local iQuestData2 = pMinor:GetQuestData2(iMajor, eType);
			local iTurnsRemaining = pMinor:GetQuestTurnsRemaining(iMajor, eType, Game.GetGameTurn() - 1);

			sToolTipText = sToolTipText .. GetQuestIconText(eType, iMajor, iMinor, iQuestData1, iQuestData2);
			sToolTipText = sToolTipText .. GetQuestTooltipText(eType, iMajor, iMinor, iQuestData1, iQuestData2);

			if iTurnsRemaining >= 0 then
				sToolTipText = sToolTipText .. " " .. Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_TURNS_REMAINING_FORMAL", iTurnsRemaining);
			end
		end
	end

	-- Threatening Barbarians event
	if pMinor:IsThreateningBarbariansEventActiveForPlayer(iMajor) then
		iNumQuests = iNumQuests + 1;
		if sToolTipText ~= "" then
			sToolTipText = sToolTipText .. "[NEWLINE]";
		end
		sToolTipText = sToolTipText .. "[ICON_BULLET]";
		sToolTipText = sToolTipText .. Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_INVADING_BARBS_FORMAL");
	end

	-- Proxy War event
	if pMinor:IsProxyWarActiveForMajor(iMajor) then
		iNumQuests = iNumQuests + 1;
		if sToolTipText ~= "" then
			sToolTipText = sToolTipText .. "[NEWLINE]";
		end
		sToolTipText = sToolTipText .. "[ICON_BULLET]";
		sToolTipText = sToolTipText .. Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_GIFT_UNIT_FORMAL");
	end

	if iNumQuests <= 0 then
		sToolTipText = Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_NONE_FORMAL");
	end

	return sToolTipText;
end

-----------------------------------------------------------------------
-- Hooks: icons
-----------------------------------------------------------------------
local function QuestIcon_Resource(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local kInfo = GameInfo.Resources[iQuestData1];
	return (kInfo ~= nil and kInfo.IconString) or "[ICON_BULLET]";
end

local function QuestIcon_FindPlayer(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local pTarget = Players[iQuestData1];
	if pTarget ~= nil and pTarget:IsMinorCiv() then
		return "[ICON_CITY_STATE]";
	end
	return "[ICON_CAPITAL]";
end

local function QuestIcon_Religion(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local kInfo = GameInfo.Religions[iQuestData1];
	return (kInfo ~= nil and kInfo.IconString) or "[ICON_BULLET]";
end

function GetGreatPersonQuestIconText(eType, iMajor, iMinor, iUnitType, iQuestData2)
	local sIconText = "[ICON_GREAT_PEOPLE]";

	if (GameInfo.Units["UNIT_ENGINEER"] ~= nil and GameInfo.Units["UNIT_ENGINEER"].ID == iUnitType) then
		sIconText = "[ICON_GREAT_ENGINEER]";
	elseif (GameInfo.Units["UNIT_GREAT_GENERAL"] ~= nil and GameInfo.Units["UNIT_GREAT_GENERAL"].ID == iUnitType) then
		sIconText = "[ICON_GREAT_GENERAL]";
	elseif (GameInfo.Units["UNIT_SCIENTIST"] ~= nil and GameInfo.Units["UNIT_SCIENTIST"].ID == iUnitType) then
		sIconText = "[ICON_GREAT_SCIENTIST]";
	elseif (GameInfo.Units["UNIT_MERCHANT"] ~= nil and GameInfo.Units["UNIT_MERCHANT"].ID == iUnitType) then
		sIconText = "[ICON_GREAT_MERCHANT]";
	elseif (GameInfo.Units["UNIT_ARTIST"] ~= nil and GameInfo.Units["UNIT_ARTIST"].ID == iUnitType) then
		sIconText = "[ICON_GREAT_ARTIST]";
	elseif (GameInfo.Units["UNIT_MUSICIAN"] ~= nil and GameInfo.Units["UNIT_MUSICIAN"].ID == iUnitType) then
		sIconText = "[ICON_GREAT_MUSICIAN]";
	elseif (GameInfo.Units["UNIT_WRITER"] ~= nil and GameInfo.Units["UNIT_WRITER"].ID == iUnitType) then
		sIconText = "[ICON_GREAT_WRITER]";
	elseif (GameInfo.Units["UNIT_GREAT_ADMIRAL"] ~= nil and GameInfo.Units["UNIT_GREAT_ADMIRAL"].ID == iUnitType) then
		sIconText = "[ICON_GREAT_ADMIRAL]";
	elseif (GameInfo.Units["UNIT_PROPHET"] ~= nil and GameInfo.Units["UNIT_PROPHET"].ID == iUnitType) then
		sIconText = "[ICON_PROPHET]";
	end

	return sIconText;
end

-----------------------------------------------------------------------
-- Hooks: tooltips
-----------------------------------------------------------------------
local function QuestTip_Resource(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local kInfo = GameInfo.Resources[iQuestData1];
	return Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_CONNECT_RESOURCE_FORMAL", (kInfo ~= nil and kInfo.Description) or "");
end

local function QuestTip_Wonder(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local kInfo = GameInfo.Buildings[iQuestData1];
	return Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_CONSTRUCT_WONDER_FORMAL", (kInfo ~= nil and kInfo.Description) or "");
end

local function QuestTip_GreatPerson(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local kInfo = GameInfo.Units[iQuestData1];
	return Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_GREAT_PERSON_FORMAL", (kInfo ~= nil and kInfo.Description) or "");
end

local function QuestTip_KillCityState(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local pTarget = Players[iQuestData1];
	return Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_KILL_CITY_STATE_FORMAL", (pTarget ~= nil and pTarget:GetNameKey()) or "");
end

local function QuestTip_Religion(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	return Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_SPREAD_RELIGION_FORMAL", Game.GetReligionName(iQuestData1));
end

function GetContestQuestTooltip(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local pMinor = Players[iMinor];
	local row = GetQuestRow(eType);
	if pMinor == nil or row == nil then
		return "";
	end

	local iLeaderScore = pMinor:GetMinorCivContestValueForLeader(eType);
	local iMajorScore = pMinor:GetMinorCivContestValueForPlayer(iMajor, eType);
	local sBase = "TXT_KEY_CITY_STATE_QUEST_" .. string.gsub(row.Type, "^MINOR_CIV_QUEST_", "");

	if pMinor:IsMinorCivContestLeader(iMajor, eType) then
		return Locale.Lookup(sBase .. "_WINNING_FORMAL", iMajorScore);
	end

	return Locale.Lookup(sBase .. "_LOSING_FORMAL", iLeaderScore, iMajorScore);
end

-----------------------------------------------------------------------
-- Hooks: text arguments
-----------------------------------------------------------------------
local function QuestArgs_CivShort(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local pTarget = Players[iQuestData1];
	return { (pTarget ~= nil and pTarget:GetCivilizationShortDescriptionKey()) or "" };
end

local function QuestArgs_PlayerName(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local pTarget = Players[iQuestData1];
	return { (pTarget ~= nil and pTarget:GetNameKey()) or "" };
end

local function QuestArgs_ResearchTech(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local kInfo = GameInfo.Technologies[iQuestData1];
	return { (kInfo ~= nil and kInfo.Description) or "" };
end

local function QuestArgs_NationalWonder(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local kInfo = GameInfo.Buildings[iQuestData1];
	return { (kInfo ~= nil and kInfo.Description) or "" };
end

local function QuestArgs_SpreadBuilding(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local kInfo = GameInfo.Buildings[iQuestData1];
	return { (kInfo ~= nil and kInfo.Description) or "", iQuestData2 };
end

local function QuestArgs_DonateGold(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	return { iQuestData1 };
end

local function QuestArgs_TradeRouteToCity(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local pPlot = Map.GetPlot(iQuestData1, iQuestData2);
	local pCity = pPlot and pPlot:GetPlotCity();
	if pCity == nil then
		return nil;
	end
	return { pCity:GetName() };
end

local function QuestTip_TradeRouteToCity(eType, iMajor, iMinor, iQuestData1, iQuestData2)
	local pPlot = Map.GetPlot(iQuestData1, iQuestData2);
	local pCity = pPlot and pPlot:GetPlotCity();
	if pCity == nil then
		return "";
	end
	return Locale.Lookup("TXT_KEY_CITY_STATE_QUEST_TRADE_ROUTE_TO_CITY_FORMAL", pCity:GetName());
end

-----------------------------------------------------------------------
-- Registry: quest type name / function name from data columns -> hook
-----------------------------------------------------------------------
tQuestIconHooks = {
	GetResourceQuestIcon = QuestIcon_Resource,
	GetGreatPersonQuestIconText = GetGreatPersonQuestIconText,
	GetFindPlayerQuestIcon = QuestIcon_FindPlayer,
	GetReligionQuestIcon = QuestIcon_Religion,
};

tQuestTooltipHooks = {
	GetResourceQuestTooltip = QuestTip_Resource,
	GetWonderQuestTooltip = QuestTip_Wonder,
	GetGreatPersonQuestTooltip = QuestTip_GreatPerson,
	GetKillCSQuestTooltip = QuestTip_KillCityState,
	GetReligionQuestTooltip = QuestTip_Religion,
	GetContestCultureQuestTooltip = GetContestQuestTooltip,
	GetContestFaithQuestTooltip = GetContestQuestTooltip,
	GetContestTechsQuestTooltip = GetContestQuestTooltip,
	GetTradeRouteToCityQuestTooltip = QuestTip_TradeRouteToCity,
};

tQuestTooltipArgs = {
	MINOR_CIV_QUEST_FIND_PLAYER = QuestArgs_CivShort,
	MINOR_CIV_QUEST_GIVE_GOLD = QuestArgs_CivShort,
	MINOR_CIV_QUEST_PLEDGE_TO_PROTECT = QuestArgs_CivShort,
	MINOR_CIV_QUEST_BULLY_CITY_STATE = QuestArgs_CivShort,
	MINOR_CIV_QUEST_DENOUNCE_MAJOR = QuestArgs_CivShort,
	MINOR_CIV_QUEST_DECLARE_WAR = QuestArgs_CivShort,
	MINOR_CIV_QUEST_CAPTURE_ORIGINAL_CAPITAL = QuestArgs_CivShort,
	MINOR_CIV_QUEST_LEAGUE_SANCTION = QuestArgs_CivShort,
	MINOR_CIV_QUEST_RESEARCH_AGREEMENT = QuestArgs_CivShort,
	MINOR_CIV_QUEST_FIND_CITY_STATE = QuestArgs_PlayerName,
	MINOR_CIV_QUEST_DISCONNECT_TRADE_ROUTE = QuestArgs_PlayerName,
	MINOR_CIV_QUEST_RESEARCH_TECH = QuestArgs_ResearchTech,
	MINOR_CIV_QUEST_CONSTRUCT_NATIONAL_WONDER = QuestArgs_NationalWonder,
	MINOR_CIV_QUEST_SPREAD_BUILDING = QuestArgs_SpreadBuilding,
	MINOR_CIV_QUEST_DONATE_GOLD = QuestArgs_DonateGold,
	MINOR_CIV_QUEST_TRADE_ROUTE_TO_CITY = QuestArgs_TradeRouteToCity,
};


function GetCityStateTraitText(iMinor)
	local strTraitText = "";
	local pMinor = Players[iMinor];
	if (pMinor ~= nil) then
		local iTrait = pMinor:GetMinorCivTrait();
		if (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_CULTURED) then
			strTraitText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_CULTURED_ADJECTIVE");
		elseif (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MILITARISTIC) then
			strTraitText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_MILITARISTIC_ADJECTIVE");
		elseif (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MARITIME) then
			strTraitText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_MARITIME_ADJECTIVE");
		elseif (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MERCANTILE) then
			strTraitText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_MERCANTILE_ADJECTIVE");
		elseif (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_RELIGIOUS) then
			strTraitText = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_RELIGIOUS_ADJECTIVE");
		end
	end

	return strTraitText;
end

function GetCityStateTraitToolTip(iMinor)
	local strTraitTT = "";
	local pMinor = Players[iMinor];
	if (pMinor ~= nil) then
		local iTrait = pMinor:GetMinorCivTrait();
		if (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_CULTURED) then
			strTraitTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_CULTURED_TT");
		elseif (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MILITARISTIC) then
			strTraitTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_MILITARISTIC_NO_UU_TT");
			if (pMinor:IsMinorCivHasUniqueUnit()) then
				local eUniqueUnit = pMinor:GetMinorCivUniqueUnit();
				if (GameInfo.Units[eUniqueUnit] ~= nil) then
					local ePrereqTech = GameInfo.Units[eUniqueUnit].PrereqTech;
					if (ePrereqTech == nil) then
						-- If no prereq then just make it Agriculture, but make sure that Agriculture is in our database. Otherwise, show the fallback tooltip.
						if (GameInfo.Technologies["TECH_AGRICULTURE"] ~= nil) then
							ePrereqTech = GameInfo.Technologies["TECH_AGRICULTURE"].ID;
						end
					end

					if (ePrereqTech ~= nil) then
						if (GameInfo.Technologies[ePrereqTech] ~= nil) then
							strTraitTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_MILITARISTIC_TT", GameInfo.Units[eUniqueUnit].Description, GameInfo.Technologies[ePrereqTech].Description);
						end
					end
				else
					print("Scripting error - City-State's unique unit not found!");
				end
			end
		elseif (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MARITIME) then
			strTraitTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_MARITIME_TT");
		elseif (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_MERCANTILE) then
			strTraitTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_MERCANTILE_TT");
		elseif (iTrait == MinorCivTraitTypes.MINOR_CIV_TRAIT_RELIGIOUS) then
			strTraitTT = Locale.ConvertTextKey("TXT_KEY_CITY_STATE_RELIGIOUS_TT");
		end
	end

	return strTraitTT;
end
