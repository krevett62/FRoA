Attribute VB_Name = "SpecificFunctions"
Option Explicit
'******************************************************************************
'CONSTANTS and CUSTOM VARIABLES
'******************************************************************************
'Constants for data
Public Const BASE_STATS As Integer = 6
Public Const FULL_STATS As Integer = 10
'Public Const ALL_STATS As Integer = 12
Public Const RESISTANCE_FACTORS As Integer = 24
Public Const MAX_LEVEL As Long = 100
Public Const DICE_BASE As Long = 100
Public Const CRITICAL_FAILURE As Long = 1
Public Const CRITICAL_SUCCESS As Long = 100
Public Const DAMAGE_CALCULATION As Long = 1 'Type of damage formula (1:att-def,2:(att*att)/(att+def),3:((att*att)/(att+def))*(1+(alvl*alvl)/(alvl+dlvl)),4:((alvl*att*att)/(alvl+att+dlvl+def))
Public Const CRITICAL_VALUE As Single = 1.5 'Critical damage multiplier (don't set this too high!!)
Public Const DEFENSE_FACTOR As Single = 0.75 'Percent damage when defending
Public Const CAMPAIGN_DATA As Integer = 13
Public Const CHAPTER_DATA As Integer = 9
'Constants for status effects
Public Const POISON As Long = 1
Public Const PARALYSIS As Long = 2
Public Const ASLEEP As Long = 4
Public Const SEALED As Long = 8
Public Const DISEASE As Long = 16
Public Const DEFENSE As Long = 32
Public Const STATE_PLOT = 64
Public Const STATE_SCRIPT_1 = 128
Public Const STATE_SCRIPT_2 = 256
Public Const HAS_ACTED As Long = 1073741824
'Constants for power options/targeting
Public Const P_SINGLE As Long = 1
Public Const P_SELF As Long = 2
Public Const P_PARTY As Long = 4
Public Const P_ENEMY As Long = 8
Public Const P_FRIENDLY As Long = 16
Public Const P_KNOWN As Long = 32
Public Const P_ENCOUNTER As Long = 64
Public Const P_DAILY As Long = 128
Public Const P_LIMITED As Long = 256
Public Const P_CRITICAL As Long = 512
Public Const P_HALVED As Long = 1024
Public Const P_DEAD As Long = 2048
Public Const P_ALWAYS As Long = 4096
Public Const P_SECONDARY As Long = 8192
Public Const P_ONHIT As Long = 16384
Public Const P_INNATE As Long = 32768
Public Const P_BATTLE As Long = 65536
Public Const P_CAMP As Long = 131072
'Constants for weapons
Public Const W_TWOHANDED As Long = 1
Public Const W_MULTITARGET As Long = 2
'Constants for character equipment slots
Public Const SLOT_WEAPON As Long = 0
Public Const SLOT_SHIELD As Long = 1
Public Const SLOT_ARMOR As Long = 2
Public Const SLOT_HELM As Long = 3
Public Const SLOT_BRACER As Long = 4
Public Const SLOT_BOOT As Long = 5
Public Const SLOT_CLOAK As Long = 6
Public Const SLOT_AMULET As Long = 7
Public Const SLOT_RING1 As Long = 8
Public Const SLOT_RING2 As Long = 9
Public Const SLOT_BELT As Long = 10
Public Const SLOT_HANDS As Long = 11 'Hands
Public Const SLOT_LEGS As Long = 12 'Legs
Public Const SLOT_MISC1 As Long = 13
Public Const SLOT_MISC2 As Long = 14
Public Const SLOT_BACKUP1 As Long = 15
Public Const SLOT_BACKUP2 As Long = 16
Public Const SLOT_QUIVER As Long = 17
Public Const SLOT_AMMO As Long = 18
Public Const SLOT_CURRENT As Long = 19
'Constants for item slots
Public Const ITEM_WEAPON As Long = 1
Public Const ITEM_SHIELD As Long = 2
Public Const ITEM_ARMOR As Long = 3
Public Const ITEM_HELM As Long = 4
Public Const ITEM_CLOAK As Long = 5
Public Const ITEM_BRACER As Long = 6
Public Const ITEM_BOOT As Long = 7
Public Const ITEM_BELT As Long = 8
Public Const ITEM_GLOVES As Long = 9
Public Const ITEM_LEGGINGS As Long = 10
Public Const ITEM_AMULET As Long = 11
Public Const ITEM_RING As Long = 12
Public Const ITEM_AMMO As Long = 13
Public Const ITEM_MISC As Long = 14
Public Const ITEM_CONSUMABLE As Long = 15
'Constants for item restrictions
Public Const C_CHAZ As Long = 1
Public Const C_ALYS As Long = 2
Public Const C_RIKA As Long = 4
Public Const C_GRYZ As Long = 8
Public Const C_RUNE As Long = 16
Public Const C_RAJA As Long = 32
Public Const C_HAHN As Long = 64
Public Const C_KYRA As Long = 128
Public Const C_WREN As Long = 256
Public Const C_DEMI As Long = 512
Public Const C_UNIQUE As Long = 1024
'Constants for level up growth
Public Const LEVELUP_STAT_A As Single = 0
Public Const LEVELUP_STAT_B As Single = 0
Public Const LEVELUP_STAT_C As Single = 1
Public Const LEVELUP_HP_A As Single = 0
Public Const LEVELUP_HP_B As Single = 0
Public Const LEVELUP_HP_C As Single = 1
Public Const LEVELUP_TP_A As Single = 0
Public Const LEVELUP_TP_B As Single = 0
Public Const LEVELUP_TP_C As Single = 1
'Constants for random generator
Public Const STANDARD As Long = 1
Public Const ELITE As Long = 2
Public Const HEROIC As Long = 4
Public Const EPIC As Long = 8
Public Const MYTHIC As Long = 16
Public Const LEGENDARY As Long = 32

Function GetStatGrowth(val1 As Long, val2 As Long, niv As Long) As Long
Dim rand As Long
rand = RandomInt(1, 100)
If rand <= val2 Then
    GetStatGrowth = Fix((LEVELUP_STAT_A * niv * niv + LEVELUP_STAT_B * niv + LEVELUP_STAT_C) * 2)
ElseIf rand <= (val1 + val2) Then
    GetStatGrowth = Fix(LEVELUP_STAT_A * niv * niv + LEVELUP_STAT_B * niv + LEVELUP_STAT_C)
End If
End Function

Function GetHPGrowth(a As Long, b As Long, c As Long, niv As Long, isHP As Boolean) As Long
Dim rand As Long
rand = RandomRoll(a, b, c)
If isHP Then
    GetHPGrowth = Fix((LEVELUP_HP_A * niv * niv + LEVELUP_HP_B * niv + LEVELUP_HP_C) * rand)
Else
    GetHPGrowth = Fix((LEVELUP_TP_A * niv * niv + LEVELUP_TP_B * niv + LEVELUP_TP_C) * rand)
End If
End Function

'Returns total skill modifier for character at pos (ability + ranks/bonus)
Function GetSkillModifier(pos As Long, skillname As String, wksheet As Worksheet) As Long
Dim n As Long, skill As Long, val As Long, result As Long, stat As String, sksheet As Worksheet
On Error GoTo ErrorHandle
'Get skill ability modifier
Set sksheet = Worksheets("Skill data")
skill = GetLine(skillname, sksheet)
stat = sksheet.Cells(skill, 2).Value2
'Get character data
n = GetCol(stat, wksheet)
val = GetSplitValue(pos, skillname, "Skills", wksheet)
result = Fix(wksheet.Cells(pos, n).Value2 / 4) + val
GetSkillModifier = result
Exit Function
ErrorHandle:
GetSkillModifier = 0
End Function

Function GetSkillList(pos As Long, wksheet As Worksheet, Optional listall = False) As String
Dim a As Long, i As Long, j As Long, skill As String, list As String, text As String, sksheet As Worksheet
a = 0
'List skills with ranks only and perception
If Not listall Then
    list = wksheet.Cells(pos, GetCol("Skills", wksheet)).Value2
    skill = GetSplitString(a, list)
    While Len(skill) <> 0
        text = text & skill & " (" & GetSkillModifier(pos, skill, wksheet) & "), "
        a = a + 2
        skill = GetSplitString(a, list)
    Wend
    If InStr(1, text, "Perception") = 0 Then text = text & "Perception (" & GetSkillModifier(pos, "Perception", wksheet) & "), "
Else
    Set sksheet = Worksheets("Skill data")
    i = GetLine("Skill", sksheet)
    j = GetSize("Skill", sksheet)
    For a = i + 2 To i + j
        skill = sksheet.Cells(a, 1).Value2
        text = text & skill & " (" & GetSkillModifier(pos, skill, wksheet) & "), "
    Next
End If
GetSkillList = Left(text, Len(text) - 2)
End Function

Function GetEquipList(pos As Long, wksheet As Worksheet) As String
Dim a As Long, equip As String, list As String, text As String
a = 0
'List equipped items
list = wksheet.Cells(pos, GetCol("Equip", wksheet)).Value2
If Len(list) <> 0 Then
'Always display weapon even if empty!
    text = GetSplitString(SLOT_WEAPON, list) & ", "
    For a = SLOT_SHIELD To SLOT_BACKUP2
        equip = GetSplitString(a, list)
        If Len(equip) <> 0 And equip <> "Empty" Then text = text & equip & ", "
    Next
    text = Left(text, Len(text) - 2)
Else
    text = "Aucun"
End If
GetEquipList = text
End Function

'Heals the selected character
Sub RestoreCharacter(pos As Long, hp As Boolean, tp As Boolean, encounter As Boolean, daily As Boolean, temp As Boolean, status As Boolean, dead As Boolean, effect As Long, wksheet As Worksheet)
Dim a As Long, b As Long, heal As Long
a = GetCol("HP", wksheet)
If dead = False And wksheet.Cells(pos, a).value <= 0 Then Exit Sub
If hp = True Then
    b = GetCol("HPmax", wksheet)
    heal = Round(wksheet.Cells(pos, b).Value2 * effect / 100, 0)
    wksheet.Cells(pos, a).Value2 = wksheet.Cells(pos, a).Value2 + heal
    If wksheet.Cells(pos, a).Value2 > wksheet.Cells(pos, b).Value2 Then wksheet.Cells(pos, a).Value2 = wksheet.Cells(pos, b).Value2
End If
If tp = True Then
    a = GetCol("TP", wksheet)
    b = GetCol("TPmax", wksheet)
    heal = Round(wksheet.Cells(pos, b).Value2 * effect / 100, 0)
    wksheet.Cells(pos, a).Value2 = wksheet.Cells(pos, a).Value2 + heal
    If wksheet.Cells(pos, a).Value2 > wksheet.Cells(pos, b).Value2 Then wksheet.Cells(pos, a).Value2 = wksheet.Cells(pos, b).Value2
End If
If encounter = True Then
    a = GetCol("Encounter", wksheet)
    b = GetCol("EncounterMax", wksheet)
    wksheet.Cells(pos, a).Value2 = wksheet.Cells(pos, b).Value2
End If
If daily = True Then
    a = GetCol("Daily", wksheet)
    b = GetCol("DailyMax", wksheet)
    wksheet.Cells(pos, a).Value2 = wksheet.Cells(pos, b).Value2
End If
If temp = True Then
    a = GetCol("M-For", wksheet)
    For b = 0 To FULL_STATS - 1
        wksheet.Cells(pos, a + b).Value2 = 0
    Next
End If
If status = True Then
    wksheet.Cells(pos, GetCol("Status", wksheet)).Value2 = 0
    wksheet.Cells(pos, GetCol("MiscStatus", wksheet)).Value2 = vbNullString
End If
End Sub

'Distribute XP/GP to the party (Game function)
Sub ApplyXP(xp As Long, gp As Long, Optional countdead As Boolean = False, Optional maxcount As Long = 0, Optional silent As Boolean = False)
Dim a As Long, i As Long, j As Long, k As Long, m As Long, num As Long, xphalf As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
If xp <> 0 Then
    i = GetLine("Party", wksheet)
    j = GetSize("Party", wksheet)
    If maxcount > 0 Then
        m = j - maxcount
        j = Application.min(j, maxcount)
    End If
    k = GetCol("HP", wksheet)
    If j > 0 Then
        If Not countdead Then
            num = 0
            For a = i + 1 To i + j
                If wksheet.Cells(a, k).Value2 > 0 Then num = num + 1
            Next
            If num > 0 Then
                xp = xp / num
            Else
                xp = 0
            End If
            For a = i + 1 To i + j
                If wksheet.Cells(a, k).Value2 > 0 Then wksheet.Cells(a, 3).Value2 = wksheet.Cells(a, 3).Value2 + xp
            Next
        Else
            xp = xp / j
            For a = i + 1 To i + j
                wksheet.Cells(a, 3).Value2 = wksheet.Cells(a, 3).Value2 + xp
            Next
        End If
    Else
        xp = 0
    End If
    'Half xp for out of party members
    If j > 0 And m > 0 Then
        If num > 0 Then
            xphalf = ((num * xp) / j) / 2
        Else
            xphalf = xp / 2
        End If
        For a = i + j + 1 To i + j + m
            wksheet.Cells(a, 3).Value2 = wksheet.Cells(a, 3).Value2 + xphalf
        Next
    End If
End If
If gp <> 0 Then
    i = GetLine("Campaign", wksheet)
    wksheet.Cells(i + 4, 1).Value2 = wksheet.Cells(i + 4, 1).Value2 + gp
End If
If Not silent Then MsgBox ("Chacun gagne " & xp & " xp et le groupe gagne " & gp & " mesetas!")
End Sub

'Distribute XP/GP to the party (DM-tool)
Sub DistributeXP(xp As Long, gp As Long)
Dim a As Long, i As Long, j As Long, k As Long, xprest As Long, gprest As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
i = GetLine("Party", wksheet)
j = GetSize("Party", wksheet)
k = GetCol("Gold", wksheet)
If j > 0 Then
    xprest = xp Mod j
    gprest = gp Mod j
    xp = Fix(xp / j)
    gp = Fix(gp / j)
    For a = i + 1 To i + j
        wksheet.Cells(a, 3).Value2 = wksheet.Cells(a, 3).Value2 + xp
        wksheet.Cells(a, k).Value2 = wksheet.Cells(a, k).Value2 + gp
    Next
    wksheet.Cells(i + 1, 3).Value2 = wksheet.Cells(i + 1, 3).Value2 + xprest
    wksheet.Cells(i + 1, k).Value2 = wksheet.Cells(i + 1, k).Value2 + gprest
End If
MsgBox (GetTranslation("Chacun gagne ") & xp & GetTranslation(" xp et ") & gp & " mesetas!")
End Sub

'******************************************************************************
'Combat functions
'******************************************************************************
'Returns value of attack depending on success (0=critical failure, 0.5=failure, 1=success, 1.5=critical success)
Function DoAttack(off As Long, def As Long, factor As Single, Target As Long, crit As Long, rand As Long) As Single
Dim val As Long, min As Long
If factor < 0 Then factor = 0
'val = Round((off - def + rand) * factor, 0)
val = Fix((off - def + rand) * factor)
If crit < Target Then crit = Target
min = Fix(crit / 10)
If ((val >= crit And rand > CRITICAL_FAILURE) Or (rand >= CRITICAL_SUCCESS)) And factor <> 0 Then
    DoAttack = CRITICAL_VALUE
ElseIf (val >= Target And rand > CRITICAL_FAILURE) And factor <> 0 Then
    DoAttack = 1
ElseIf val <= min Or rand <= CRITICAL_FAILURE Then
    DoAttack = 0
Else
    DoAttack = 0.5
End If
End Function

'Returns the damage done by an attack
Function DoDamage(off As Long, alvl As Long, def As Long, dlvl As Long, factor As Single, variance As Single, Optional style As Long = DAMAGE_CALCULATION) As Long
Dim lrng As Long, hrng As Long
'Type of damage formula (1:att-def,2:(att*att)/(att+def),3:((att*att)/(att+def))*(1+(alvl*alvl)/(alvl+dlvl)),4:((alvl*att*att)/(alvl+att+dlvl+def))
Select Case style
    Case 1
        lrng = Fix((off * factor - def * Sgn(factor)) * (100 - variance) / 100)
        hrng = Fix((off * factor - def * Sgn(factor)) * (100 + variance) / 100)
    Case 2
        lrng = Fix((off * off * factor / (off + def) * Sgn(factor)) * (100 - variance) / 100)
        hrng = Fix((off * off * factor / (off + def) * Sgn(factor)) * (100 + variance) / 100)
    Case 3
        lrng = Fix((off * off * factor / (off + def) * Sgn(factor)) * (1 + alvl * alvl / (alvl + dlvl)) * (100 - variance) / 100)
        hrng = Fix((off * off * factor / (off + def) * Sgn(factor)) * (1 + alvl * alvl / (alvl + dlvl)) * (100 + variance) / 100)
    Case 4
        lrng = Fix((alvl * off * off * factor / (alvl + off + dlvl + def) * Sgn(factor)) * (100 - variance) / 100)
        hrng = Fix((alvl * off * off * factor / (alvl + off + dlvl + def) * Sgn(factor)) * (100 + variance) / 100)
    Case Else
        lrng = Fix((off * factor - def * Sgn(factor)) * (100 - variance) / 100)
        hrng = Fix((off * factor - def * Sgn(factor)) * (100 + variance) / 100)
End Select
If lrng * Sgn(factor) <= 0 Then lrng = Sgn(factor)
If hrng * Sgn(factor) <= 0 Then hrng = Sgn(factor)
DoDamage = RandomInt(lrng, hrng)
End Function

'Returns true if effect is successful
Function DoEffect(off As Long, def As Long, factor As Single, Target As Long) As Boolean
Dim rand As Long, val As Long
If factor < 0 Then factor = 0
rand = RandomRoll(1, DICE_BASE, 0)
val = Round((off - def + rand) * factor, 0)
If ((val >= Target And rand > CRITICAL_FAILURE) Or (rand >= CRITICAL_SUCCESS)) And factor <> 0 Then
    DoEffect = True
Else
    DoEffect = False
End If
End Function

'Apply attack result
Sub ApplyEffect(offpos As Long, defpos As Long, dmg As Long, primary As String, Target As String, Success As Boolean, Optional effect As Boolean = False, Optional secondary As String = vbNullString)
Dim i As Long, stat As Long, tempstat As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
If Success = False Then Exit Sub
Select Case primary
    'Damage/Stat reduction
    Case "Damage": Select Case Target
        Case "For", "Con", "Dex", "Agi", "Int", "Men", "Att", "Mag", "Def", "Mdf"
            stat = GetCol(Target, wksheet)
            tempstat = GetCol("M-" & Target, wksheet)
            Call ApplyDispel(defpos, tempstat)
            Call ApplyDamage(defpos, dmg, tempstat, -wksheet.Cells(defpos, stat).Value2, 0)
        Case "HP", "TP"
            stat = GetCol(Target & "max", wksheet)
            tempstat = GetCol(Target, wksheet)
            Call ApplyDamage(defpos, dmg, tempstat, 0, wksheet.Cells(defpos, stat).Value2)
        Case "All stats"
            stat = GetCol("For", wksheet)
            tempstat = GetCol("M-For", wksheet)
            For i = 0 To 5
                Call ApplyDispel(defpos, i + tempstat)
                Call ApplyDamage(defpos, dmg, i + tempstat, -wksheet.Cells(defpos, i + stat).Value2)
            Next
        Case Else: GoTo NoEffect
    End Select
    'HP/MP drain
    Case "Drain": Select Case Target
        Case "HP", "TP"
            stat = GetCol(Target & "max", wksheet)
            tempstat = GetCol(Target, wksheet)
            Call ApplyDrain(offpos, defpos, dmg, tempstat, 0, wksheet.Cells(defpos, stat).Value2, 0, wksheet.Cells(offpos, stat).Value2)
        Case Else: GoTo NoEffect
    End Select
    'Healing/Stat boost
    Case "Boost": Select Case Target
        Case "For", "Con", "Dex", "Agi", "Int", "Men", "Att", "Mag", "Def", "Mdf"
            stat = GetCol(Target, wksheet)
            tempstat = GetCol("M-" & Target, wksheet)
            Call ApplyDispel(defpos, tempstat)
            Call ApplyBoost(defpos, dmg, tempstat, -wksheet.Cells(defpos, i + stat).Value2)
        Case "HP", "TP"
            stat = GetCol(Target & "max", wksheet)
            tempstat = GetCol(Target, wksheet)
            Call ApplyBoost(defpos, dmg, tempstat, 0, wksheet.Cells(defpos, stat).Value2)
        Case "All stats"
            stat = GetCol("For", wksheet)
            tempstat = GetCol("M-For", wksheet)
            For i = 0 To 5
                Call ApplyDispel(defpos, i + tempstat)
                Call ApplyBoost(defpos, dmg, i + tempstat, -wksheet.Cells(defpos, i + stat).Value2)
            Next
        Case Else: GoTo NoEffect
    End Select
    'Dispel status/stat bonus
    Case "Dispel": Select Case Target
        Case "For", "Con", "Dex", "Agi", "Int", "Men", "Att", "Mag", "Def", "Mdf"
            stat = GetCol(Target, wksheet)
            tempstat = GetCol("M-" & Target, wksheet)
            Call ApplyDispel(defpos, tempstat)
        Case "All stats"
            stat = GetCol("For", wksheet)
            tempstat = GetCol("M-For", wksheet)
            For i = 0 To 9
                Call ApplyDispel(defpos, i + tempstat)
            Next
        Case "All status": wksheet.Cells(defpos, GetCol("Status", wksheet)).Value2 = 0
        Case "Poison": Call RemoveStatus(defpos, POISON)
        Case "Disease": Call RemoveStatus(defpos, DISEASE)
        Case "Paralysis": Call RemoveStatus(defpos, PARALYSIS)
        Case "Sleep": Call RemoveStatus(defpos, ASLEEP)
        Case "Seals": Call RemoveStatus(defpos, SEALED)
        Case Else: GoTo NoEffect
    End Select
    'Death effect
    Case "Death"
        stat = GetCol("HP", wksheet)
        Call ApplyDamage(defpos, wksheet.Cells(defpos, stat).Value2, stat, 0)
    'Action that deal only secondary effect
    Case "Effect": Select Case Target
        Case "Poison": Call ApplyStatus(defpos, POISON)
        Case "Disease": Call ApplyStatus(defpos, DISEASE)
        Case "Paralysis": Call ApplyStatus(defpos, PARALYSIS)
        Case "Sleep": Call ApplyStatus(defpos, ASLEEP)
        Case "Seals": Call ApplyStatus(defpos, SEALED)
        Case Else: GoTo NoEffect
    End Select
    Case Else: GoTo NoEffect
End Select
'Secondary attack effect
If effect = False Then Exit Sub
Select Case secondary
    Case "Death"
        stat = GetCol("HP", wksheet)
        Call ApplyDamage(defpos, wksheet.Cells(defpos, stat).Value2, stat, 0)
    Case "Poison": Call ApplyStatus(defpos, POISON)
    Case "Disease": Call ApplyStatus(defpos, DISEASE)
    Case "Paralysis": Call ApplyStatus(defpos, PARALYSIS)
    Case "Sleep": Call ApplyStatus(defpos, ASLEEP)
    Case "Seals": Call ApplyStatus(defpos, SEALED)
    Case "Cure status"
        stat = GetCol("Status", wksheet)
        wksheet.Cells(defpos, stat).Value2 = 0
    Case Else: MsgBox (wksheet.Cells(defpos, 1).Value2 & " is affected by secondary effect from action!")
End Select
Exit Sub
NoEffect:
MsgBox ("Aucun effet n'a été appliqué, vérifiez que le type selectionné est compatible!")
End Sub

'Apply damage effect
Sub ApplyDamage(defpos As Long, dmg As Long, targetval As Long, Optional minval As Long = -1000000000, Optional maxval As Long = 1000000000)
Dim wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
wksheet.Cells(defpos, targetval).Value2 = wksheet.Cells(defpos, targetval).Value2 - dmg
If wksheet.Cells(defpos, targetval).Value2 > maxval Then wksheet.Cells(defpos, targetval).Value2 = maxval
If wksheet.Cells(defpos, targetval).Value2 < minval Then wksheet.Cells(defpos, targetval).Value2 = minval
End Sub

'Apply drain effect
Sub ApplyDrain(offpos As Long, defpos As Long, dmg As Long, targetval As Long, Optional minval1 As Long = 0, Optional maxval1 As Long = 1000000000, Optional minval2 As Long = 0, Optional maxval2 As Long = 1000000000)
Dim wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
wksheet.Cells(offpos, targetval).Value2 = wksheet.Cells(offpos, targetval).Value2 + dmg
wksheet.Cells(defpos, targetval).Value2 = wksheet.Cells(defpos, targetval).Value2 - dmg
If wksheet.Cells(defpos, targetval).Value2 > maxval1 Then wksheet.Cells(defpos, targetval).Value2 = maxval1
If wksheet.Cells(offpos, targetval).Value2 > maxval2 Then wksheet.Cells(offpos, targetval).Value2 = maxval2
If wksheet.Cells(defpos, targetval).Value2 < minval1 Then wksheet.Cells(defpos, targetval).Value2 = minval1
If wksheet.Cells(offpos, targetval).Value2 < minval2 Then wksheet.Cells(offpos, targetval).Value2 = minval2
End Sub

'Apply boost effect
Sub ApplyBoost(defpos As Long, dmg As Long, targetval As Long, Optional minval As Long = -1000000000, Optional maxval As Long = 1000000000)
Dim wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
wksheet.Cells(defpos, targetval).Value2 = wksheet.Cells(defpos, targetval).Value2 + dmg
If wksheet.Cells(defpos, targetval).Value2 > maxval Then wksheet.Cells(defpos, targetval).Value2 = maxval
If wksheet.Cells(defpos, targetval).Value2 < minval Then wksheet.Cells(defpos, targetval).Value2 = minval
End Sub

'Apply dispel effect
Sub ApplyDispel(defpos As Long, targetval As Long)
Dim wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
wksheet.Cells(defpos, targetval).Value2 = 0
End Sub

'Apply status effect
Sub ApplyStatus(pos As Long, state As Long)
Dim i As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
i = GetCol("Status", wksheet)
'Check for immunity
If (state And wksheet.Cells(pos, i + 1).Value2) > 0 Then
    MsgBox (wksheet.Cells(pos, 1).Value2 & " is immune to " & GetStatusName(state))
    Exit Sub
End If
If Not (state And wksheet.Cells(pos, i).Value2) > 0 Then
    wksheet.Cells(pos, i).Value2 = wksheet.Cells(pos, i).Value2 + state
End If
End Sub

'Remove status effect
Sub RemoveStatus(pos As Long, state As Long)
Dim i As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
i = GetCol("Status", wksheet)
If (state And wksheet.Cells(pos, i).Value2) > 0 Then
    wksheet.Cells(pos, i).Value2 = wksheet.Cells(pos, i).Value2 - state
End If
End Sub

'Remove all temporary status effect
Sub RemoveTemporaryStatus(pos As Long)
Dim i As Long, state As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
i = GetCol("Status", wksheet)
state = wksheet.Cells(pos, i).Value2
If (state And DEFENSE) > 0 Then state = state - DEFENSE
If (state And ASLEEP) > 0 Then state = state - ASLEEP
If (state And SEALED) > 0 Then state = state - SEALED
If (state And STATE_SCRIPT_1) > 0 Then state = state - STATE_SCRIPT_1
If (state And STATE_SCRIPT_2) > 0 Then state = state - STATE_SCRIPT_2
wksheet.Cells(pos, i).Value2 = state
End Sub

'Return true if the character is affected by the specified state
Function GetStatus(pos As Long, state As Long) As Boolean
Dim i As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
i = GetCol("Status", wksheet)
GetStatus = state And wksheet.Cells(pos, i).Value2
End Function

'Returns true if the character is immune to the specified state
Function GetImmune(pos As Long, state As Long) As Boolean
Dim i As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
i = GetCol("Immune", wksheet)
GetImmune = state And wksheet.Cells(pos, i).Value2
End Function

'Returns a name from a state value
Function GetStatusName(state As Long) As String
If state And POISON Then GetStatusName = "Poison"
If state And DISEASE Then GetStatusName = "Disease"
If state And SEALED Then GetStatusName = "Seal"
If state And PARALYSIS Then GetStatusName = "Paralysis"
If state And ASLEEP Then GetStatusName = "Sleep"
End Function

Sub AddEquipStat(i As Long, j As Long, stat As Long, res As Long, istat As Long, ires As Long, wksheet As Worksheet, isheet As Worksheet)
Dim a As Long
For a = 0 To FULL_STATS - 1
    wksheet.Cells(i, a + stat).Value2 = wksheet.Cells(i, a + stat).Value2 + isheet.Cells(j, a + istat).Value2
Next
For a = 0 To RESISTANCE_FACTORS - 1
    wksheet.Cells(i, a + res).Value2 = wksheet.Cells(i, a + res).Value2 * isheet.Cells(j, a + ires).Value2
Next
End Sub

Sub SwitchEquipment(i As Long)
Dim a As Long, j As Long, stat As Long, istat As Long, res As Long, ires As Long, current As String, equip As String, switch(SLOT_WEAPON To SLOT_CURRENT) As String, isheet As Worksheet, wksheet As Worksheet
Dim item As Variant, itemlist As Variant
Set wksheet = Worksheets("Battle sheet")
Set isheet = Worksheets("Item data")
If i > 0 Then
    j = GetCol("Equip", wksheet)
    current = wksheet.Cells(i, j).Value2
    For a = SLOT_WEAPON To SLOT_CURRENT
        switch(a) = GetSplitString(a, current)
    Next
    If Len(current) = 0 Or Len(switch(SLOT_BACKUP1)) = 0 Then
        MsgBox ("Ce personnage n'a aucun équipement secondaire!")
        Exit Sub
    End If
    stat = GetCol("E-For", wksheet)
    res = GetCol("E-Physical", wksheet)
    istat = GetCol("For", isheet)
    ires = GetCol("Physical", isheet)
    'reset character e-stats and e-weight to 0
    Call BeforeWrite
    For a = 0 To FULL_STATS - 1
        wksheet.Cells(i, a + stat).Value2 = 0
    Next
    For a = 0 To RESISTANCE_FACTORS - 1
        wksheet.Cells(i, a + res).Value2 = 1
    Next
    'add each equipment stat to character e-stat
    itemlist = Array(switch(SLOT_BACKUP1), switch(SLOT_BACKUP2), switch(2), switch(3), switch(4), switch(5), switch(6), switch(7), switch(8), switch(9), switch(10), switch(11), switch(12), switch(13), switch(14))
    For Each item In itemlist
        j = GetLine(CStr(item), isheet)
        equip = equip & item & "//"
        If j > 0 Then Call AddEquipStat(i, j, stat, res, istat, ires, wksheet, isheet)
    Next
    'Don't add stats for backup weapon/shield and ammo
    equip = equip & switch(SLOT_WEAPON) & "//"
    equip = equip & switch(SLOT_SHIELD) & "//"
    equip = equip & switch(SLOT_QUIVER) & "//"
    equip = equip & switch(SLOT_AMMO) & "//"
    'Add a marker for primary/secondary weapon equipped
    If GetValue(switch(SLOT_CURRENT)) = 0 Then
        equip = equip & "1//"
    Else
        equip = equip & "0//"
    End If
    'save equipment string for character
    j = GetCol("Equip", wksheet)
    wksheet.Cells(i, j).Value2 = equip
    Call AfterWrite
End If
End Sub


