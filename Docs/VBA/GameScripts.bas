Attribute VB_Name = "GameScripts"
Option Explicit
'Constants
Private Const STATS_STRING As String = "ForConDexAgiIntMenAttMagDefMdf"
Private Const STATUS_STRING As String = "PoisonParalysisSleepSeals"
Private Const POWERLIST_HEALING As String = "Nasar,Nares,Gisar,Gires,Sar,Res"
Private Const POWERLIST_BUFF As String = "Magic barrier,Reinforce,Deban,Barrier,Shift,Saner"
'Private Const POWERLIST_DISABLING As String = "Mindblast,Possession"
'Private Const POWERLIST_DISPEL As String = "Canceling"
'Public variables
Public party(0 To 5) As Long, enemy(0 To 5) As Long
Public Battle_Speed As Long
'Custom var type
Public Type AIData
    name As String
    data As Variant
    targettype As Long
    targetvalue As Long
End Type

'******************************************************************************
'Generic game utility scripts
'******************************************************************************
Function ParseScript() As Variant
Dim num As Long, Length As Long, filepath As String, data As String
filepath = GetFilePath(ThisWorkbook.path & "\PSIV script.txt", DATA_FOLDER)
If Len(filepath) = 0 Then
    MsgBox ("Error while reading game script file!")
    Exit Function
End If
num = FreeFile
Length = FileLen(filepath)
Open filepath For Binary Access Read As #num
data = Space(Length)
Get #num, , data
'ParseScript = split(data, Chr(10))
ParseScript = split(data, vbCrLf)
Close #num
End Function

Private Sub AddCutsceneImage(imagepath As String, itempic As Control, Optional controlsize As Boolean = False, Optional width As Long = 0, Optional height As Long = 0, Optional text As String = vbNullString, Optional textbox As Control)
Dim pic As Object
imagepath = GetFilePath(imagepath, "cutscenes\")
If Len(imagepath) <> 0 Then
    If controlsize Then
        Set pic = CreateObject("WIA.ImageFile")
        pic.LoadFile imagepath
        itempic.height = IIf(height <> 0, height, pic.height)
        itempic.width = IIf(width <> 0, width, pic.width)
        Set pic = Nothing
    End If
    itempic.picture = LoadPictureGDI(imagepath)
    itempic.Visible = True
End If
If Len(text) <> 0 Then textbox.value = text
End Sub

Private Sub ClearCutscene(clearpic As Boolean, cleartext As Boolean)
Dim cCont As Object
With ArenaCutscene
    If clearpic Then
        For Each cCont In .Controls
            If TypeName(cCont) = "Image" Then
                cCont.picture = Nothing
                If cCont.name <> "Image2" Then cCont.Visible = False 'Keep black background!
            End If
        Next
    End If
    If cleartext Then .TextBox1.value = vbNullString
End With
End Sub

Private Sub PlayDialog(data As Variant, startline As Long, endline As Long, Optional isCutscene As Boolean = False)
Dim a As Long, value() As String
'Sanity check
If startline <= 1 Then Exit Sub
'Play selected dialog lines from file
If Not isCutscene Then
    Load ArenaDialog
    With ArenaDialog
        For a = startline To endline
            value = split(CStr(data(a)), ":")
            If UBound(value) > 0 Then Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Portraits\" & value(0), .Image1, False, 0, 0, value(1), .TextBox1)
            .show
        Next
    End With
    Unload ArenaDialog
Else
    With ArenaCutscene
        For a = startline To endline
            value = split(CStr(data(a)), ":")
            If UBound(value) > 0 Then Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Portraits\" & value(0), .Image1, False, 0, 0, value(1), .TextBox1)
            .show
        Next
    End With
End If
End Sub

Private Function GetDialogLine(data As Variant, ref As String) As Long
Dim a As Long, max As Long
a = LBound(data)
max = UBound(data)
'find reference line
While data(a) <> ref
    a = a + 1
    If a > max Then Exit Function
Wend
GetDialogLine = a
End Function

'******************************************************************************
'Targeting and power selection functions for AI
'******************************************************************************
'Return num of characters alive from list with less than fract % hp ramaining
Function GetNumAlive(list As Variant, Optional fract As Long = 100) As Long
Dim j As Long, k As Long, n As Long, nb As Long, num As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
j = GetCol("HP", wksheet)
k = GetCol("HPmax", wksheet)
nb = list(0)
num = 0
For n = 1 To nb
    If wksheet.Cells(list(n), j).Value2 > 0 And wksheet.Cells(list(n), j).Value2 <= Fix(fract * wksheet.Cells(list(n), k).Value2 / 100) Then num = num + 1
Next
GetNumAlive = num
End Function

Private Function GetNextAlive(i As Long) As Long
Dim j As Long, n As Long, num As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
j = GetCol("HP", wksheet)
n = GetLine("Enemy", wksheet)
num = i + 1
While num <> i And wksheet.Cells(num, j).Value2 = 0
    num = num + 1
    If wksheet.Cells(num, 1).Value2 = vbNullString Then num = n + 1
Wend
GetNextAlive = num
End Function

Function GetTarget(list As Variant) As Long
Dim i As Long, j As Long, n As Long, nb As Long, num As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
j = GetCol("HP", wksheet)
nb = list(0)
For n = 1 To nb
    If wksheet.Cells(list(n), j).Value2 > 0 Then num = num + 1
Next
If num = 0 Then i = -1
n = RandomInt(1, nb)
While i = 0
    i = list(n)
    If wksheet.Cells(i, j).Value2 <= 0 Then i = 0
    n = n + 1
    If n > nb Then n = 1
Wend
GetTarget = i
End Function

Private Function GetHealingTarget(power As Variant, wksheet As Worksheet, Optional fract As Long = 50, Optional selfpos As Long = 0, Optional selectval As Long = 100) As Long
Dim a As Long, j As Long, k As Long, m As Long, n As Long, num As Long, targetlist() As Long
'Chance to choose
GetHealingTarget = 0
If RandomInt(1, 100) > selectval Then Exit Function
'Offset for reading power data
k = 3
m = GetCol("HP", wksheet)
n = GetCol("HPmax", wksheet)
j = GetCol(CStr(power(1, k + 20)), wksheet) 'Damage element
num = 0
If selfpos <> 0 Then
    If wksheet.Cells(selfpos, m).Value2 > 0 And wksheet.Cells(selfpos, m).Value2 <= Fix(fract * wksheet.Cells(selfpos, n).Value2 / 100) And wksheet.Cells(selfpos, j).Value2 > 0 Then GetHealingTarget = selfpos
Else
    For a = 1 To enemy(0)
        If wksheet.Cells(enemy(a), m).Value2 > 0 And wksheet.Cells(enemy(a), m).Value2 <= Fix(fract * wksheet.Cells(enemy(a), n).Value2 / 100) And wksheet.Cells(enemy(a), j).Value2 > 0 Then
            num = num + 1
            ReDim Preserve targetlist(num)
            targetlist(num) = enemy(a)
        End If
    Next
    If num > 0 Then GetHealingTarget = targetlist(RandomInt(1, num))
End If
End Function

Private Function GetBoostTarget(power As Variant, wksheet As Worksheet, Optional selfpos As Long = 0, Optional selectval As Long = 100) As Long
Dim a As Long, k As Long, m As Long, n As Long, num As Long, total As Long, testall As Boolean, targetlist() As Long
'Chance to choose
GetBoostTarget = 0
If RandomInt(1, 100) > selectval Then Exit Function
'Offset for reading power data
k = 3
m = GetCol("HP", wksheet)
n = GetCol("M-" & CStr(power(1, k + 13)), wksheet) 'Target temporary stat
If n = 0 Then 'Probably boost all stats
    n = GetCol("M-For", wksheet)
    testall = True
End If
num = 0
If selfpos <> 0 Then
    total = IIf(testall, Application.WorksheetFunction.Sum(wksheet.Range(wksheet.Cells(selfpos, n), wksheet.Cells(selfpos, n + FULL_STATS - 1))), wksheet.Cells(selfpos, n).Value2)
    If wksheet.Cells(selfpos, m).Value2 > 0 And total <= 0 Then GetBoostTarget = selfpos
Else
    For a = 1 To enemy(0)
        total = IIf(testall, Application.WorksheetFunction.Sum(wksheet.Range(wksheet.Cells(enemy(a), n), wksheet.Cells(enemy(a), n + FULL_STATS - 1))), wksheet.Cells(enemy(a), n).Value2)
        If wksheet.Cells(enemy(a), m).Value2 > 0 And total <= 0 Then
            num = num + 1
            ReDim Preserve targetlist(num)
            targetlist(num) = enemy(a)
        End If
    Next
    If num > 0 Then GetBoostTarget = targetlist(RandomInt(1, num))
End If
End Function

Private Function GetDebuffTarget(power As Variant, wksheet As Worksheet, Optional selectval As Long = 100) As Long
Dim a As Long, b As Long, j As Long, k As Long, m As Long, n As Long, X As Long, Y As Long, rand As Long, num As Long, total As Long, testall As Boolean, targetlist() As Long
'Chance to choose
GetDebuffTarget = 0
If RandomInt(1, 100) > selectval Then Exit Function
'Offset for reading power data
k = 3
m = GetCol("HP", wksheet)
n = GetCol("M-" & CStr(power(1, k + 13)), wksheet) 'Target temporary stat
If n = 0 Then 'Probably debuff all stats
    n = GetCol("M-For", wksheet)
    testall = True
End If
j = GetCol(CStr(power(1, k + 22)), wksheet) 'Hit element
num = 0
For a = 1 To party(0)
    total = IIf(testall, Application.WorksheetFunction.Sum(wksheet.Range(wksheet.Cells(party(a), n), wksheet.Cells(party(a), n + FULL_STATS - 1))), wksheet.Cells(party(a), n).Value2)
    If wksheet.Cells(party(a), m).Value2 > 0 And total >= 0 And wksheet.Cells(party(a), j).Value2 >= 0.5 Then
        num = num + 1
        ReDim Preserve targetlist(1, num)
        targetlist(0, num) = party(a)
        targetlist(1, num) = MAX_PARTY_SIZE + 1 - a
    End If
Next
If num > 0 Then
    b = 0
    For X = 1 To num
        b = b + targetlist(1, X)
    Next
    X = 1
    Y = 0
    rand = RandomInt(1, b)
    While Y + targetlist(1, X) < rand
        Y = Y + targetlist(1, X)
        X = X + 1
    Wend
    GetDebuffTarget = targetlist(0, X)
End If
End Function

Private Function GetDispelTarget(power As Variant, wksheet As Worksheet, Optional selectval As Long = 100) As Long
Dim a As Long, k As Long, m As Long, n As Long, num As Long, total As Long, testall As Boolean, targetlist() As Long
'Chance to choose
GetDispelTarget = 0
If RandomInt(1, 100) > selectval Then Exit Function
'Offset for reading power data
k = 3
m = GetCol("HP", wksheet)
n = GetCol("M-" & CStr(power(1, k + 13)), wksheet) 'Target temporary stat
If n = 0 Then 'Probably debuff all stats
    n = GetCol("M-For", wksheet)
    testall = True
End If
num = 0
For a = 1 To party(0)
    total = IIf(testall, Application.WorksheetFunction.Sum(wksheet.Range(wksheet.Cells(party(a), n), wksheet.Cells(party(a), n + FULL_STATS - 1))), wksheet.Cells(party(a), n).Value2)
    If wksheet.Cells(party(a), m).Value2 > 0 And total > 0 Then
        num = num + 1
        ReDim Preserve targetlist(num)
        targetlist(num) = party(a)
    End If
Next
If num > 0 Then GetDispelTarget = targetlist(RandomInt(1, num))
End Function

Private Function GetStatusTarget(power As Variant, wksheet As Worksheet, Optional selectval As Long = 100) As Long
Dim a As Long, b As Long, j As Long, k As Long, m As Long, n As Long, X As Long, Y As Long, rand As Long, num As Long, state As Long, targetlist() As Long
'Chance to choose
GetStatusTarget = 0
If RandomInt(1, 100) > selectval Then Exit Function
'Offset for reading power data
k = 3
m = GetCol("HP", wksheet)
n = GetCol("Status", wksheet)
j = GetCol(CStr(power(1, k + 22)), wksheet) 'Hit element
Select Case CStr(power(1, k + 13))
    Case "Paralysis": state = PARALYSIS
    Case "Sleep": state = ASLEEP
    Case "Poison": state = POISON
    Case "Seals": state = SEALED
End Select
num = 0
For a = 1 To party(0)
    If wksheet.Cells(party(a), m).Value2 > 0 And Not (wksheet.Cells(party(a), n).Value2 And state) > 0 And wksheet.Cells(party(a), j).Value2 >= 0.5 Then
        num = num + 1
        ReDim Preserve targetlist(1, num)
        targetlist(0, num) = party(a)
        targetlist(1, num) = MAX_PARTY_SIZE + 1 - a
    End If
Next
If num > 0 Then
    b = 0
    For X = 1 To num
        b = b + targetlist(1, X)
    Next
    X = 1
    Y = 0
    rand = RandomInt(1, b)
    While Y + targetlist(1, X) < rand
        Y = Y + targetlist(1, X)
        X = X + 1
    Wend
    GetStatusTarget = targetlist(0, X)
End If
End Function

Private Function GetDeathspellTarget(power As Variant, wksheet As Worksheet, Optional selectval As Long = 100) As Long
Dim a As Long, b As Long, j As Long, k As Long, m As Long, X As Long, Y As Long, rand As Long, num As Long, targetlist() As Long
'Chance to choose
GetDeathspellTarget = 0
If RandomInt(1, 100) > selectval Then Exit Function
'Offset for reading power data
k = 3
m = GetCol("HP", wksheet)
j = GetCol(CStr(power(1, k + 22)), wksheet) 'Hit element
num = 0
For a = 1 To party(0)
    If wksheet.Cells(party(a), m).Value2 > 0 And wksheet.Cells(party(a), j).Value2 >= 0.5 Then
        num = num + 1
        ReDim Preserve targetlist(1, num)
        targetlist(0, num) = party(a)
        targetlist(1, num) = MAX_PARTY_SIZE + 1 - a
    End If
Next
If num > 0 Then
    b = 0
    For X = 1 To num
        b = b + targetlist(1, X)
    Next
    X = 1
    Y = 0
    rand = RandomInt(1, b)
    While Y + targetlist(1, X) < rand
        Y = Y + targetlist(1, X)
        X = X + 1
    Wend
    GetDeathspellTarget = targetlist(0, X)
End If
End Function

Private Function GetDamageTarget(power As Variant, wksheet As Worksheet, Optional selectval As Long = 100) As Long
Dim a As Long, b As Long, k As Long, m As Long, n As Long, X As Long, Y As Long, rand As Long, num As Long, targetlist() As Long
'Chance to choose
GetDamageTarget = 0
If RandomInt(1, 100) > selectval Then Exit Function
'Offset for reading power data
k = 3
m = GetCol("HP", wksheet)
n = GetCol(CStr(power(1, k + 20)), wksheet) 'Damage element
If n = 0 Then n = GetCol("Physical", wksheet) 'If using "weapon" as an element for an enemy it is needed!
num = 0
For a = 1 To party(0)
    If wksheet.Cells(party(a), m).Value2 > 0 And wksheet.Cells(party(a), n).Value2 >= 0.5 Then
        num = num + 1
        ReDim Preserve targetlist(1, num)
        targetlist(0, num) = party(a)
        targetlist(1, num) = MAX_PARTY_SIZE + 1 - a
    End If
Next
If num > 0 Then
    b = 0
    For X = 1 To num
        b = b + targetlist(1, X)
    Next
    X = 1
    Y = 0
    rand = RandomInt(1, b)
    While Y + targetlist(1, X) < rand
        Y = Y + targetlist(1, X)
        X = X + 1
    Wend
    GetDamageTarget = targetlist(0, X)
End If
End Function

Private Function GetPowerFromList(knownlist As String, choicelist As String) As String
Dim n As Long, nb As Long, num As Long, list() As String, result() As String
GetPowerFromList = vbNullString
If Len(knownlist) = 0 Then Exit Function
list = split(choicelist, ",")
For n = LBound(list) To UBound(list)
    If IsStringInList(list(n), knownlist) > 0 Then
        num = num + 1
        ReDim result(num)
        result(num) = list(n)
    End If
Next
If num > 0 Then
    nb = RandomInt(1, num)
    GetPowerFromList = result(num)
End If
End Function

Private Function GetPowerWeight(name As String) As Long
Dim i As Long, n As Long, psheet As Worksheet
Set psheet = Worksheets("Power data")
i = GetLine(name, psheet)
n = GetCol("RandomVal", psheet)
GetPowerWeight = 1
If i > 0 Then GetPowerWeight = Application.max(1, psheet.Cells(i, n).Value2)
End Function

Private Function GetRandomPower(knownlist As String, Optional chance As Long = 100) As String
Dim n As Long, X As Long, Y As Long, nb As Long, num As Long, name As String, result() As Variant
GetRandomPower = vbNullString
If Len(knownlist) = 0 Then Exit Function
If RandomInt(1, 100) > chance Then Exit Function
num = GetSplitSize(knownlist)
ReDim result(1, num)
For n = 0 To num
    name = GetSplitString(n, knownlist)
    result(0, n) = name
    result(1, n) = GetPowerWeight(name)
Next
nb = 0
For n = 0 To num
    nb = nb + result(1, n)
Next
X = 0
Y = 0
num = RandomInt(1, nb)
While Y + result(1, X) < num
    Y = Y + result(1, X)
    X = X + 1
Wend
GetRandomPower = CStr(result(0, X))
End Function

Private Function GetPowerTargetType(power As Variant) As Long
Dim k As Long
'Offset for reading power data
k = 3
If (power(1, k + 23) And P_SINGLE) > 0 Then
    GetPowerTargetType = P_SINGLE
ElseIf (power(1, k + 23) And P_SELF) > 0 Then
    GetPowerTargetType = P_SELF
ElseIf (power(1, k + 23) And P_PARTY) > 0 Then
    GetPowerTargetType = P_PARTY
ElseIf (power(1, k + 23) And P_ENEMY) > 0 Then
    GetPowerTargetType = P_ENEMY
End If
If power(1, k + 12) = "Boost" And GetPowerTargetType = P_SINGLE Then GetPowerTargetType = P_FRIENDLY
End Function

Private Function GetHPPercent(pos As Long, wksheet As Worksheet) As Long
Dim m As Long, n As Long
m = GetCol("HP", wksheet)
n = GetCol("HPmax", wksheet)
GetHPPercent = 0
If pos <> 0 Then GetHPPercent = Fix(100 * wksheet.Cells(pos, m).Value2 / wksheet.Cells(pos, n).Value2)
End Function

'******************************************************************************************
'Main routine when action is chosen (use GetPowerData(powername) to get data from a power!)
'******************************************************************************************
Sub ApplyPower(i As Long, j As Long, power As Variant, Optional silent As Boolean = False, Optional wname As String = vbNullString, Optional menu As Boolean = False)
Dim k As Long, fontcolor As Long, backcolor As Long, hp As Long, off As Long, def As Long, num As Long, elt As Long, dmg As Long, att As Single, defstate As Single, eff As Boolean, Success As Boolean, text As String, script As String, weapon As String, onhit As Variant, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
'Test if defending
If power(1, 1) = "Defense" Then
    Call ApplyStatus(i, DEFENSE)
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is defending!", RGB(28, 28, 255), RGB(224, 224, 224), ArenaCombat.Label12)
    Exit Sub
End If
k = 3
'Get power script if any
script = CStr(power(1, k + 25))
If Len(script) <> 0 Then
    If Application.Run(script, i, j, wksheet) Then Exit Sub
End If
'Test action success
hp = GetCol("HP", wksheet)
off = GetCol(CStr(power(1, k)), wksheet)
def = GetCol(CStr(power(1, k + 2)), wksheet)
elt = GetCol(CStr(power(1, k + 22)), wksheet)
If elt = 0 Then elt = GetCol("None", wksheet)
num = RandomRoll(1, DICE_BASE, 0)
att = DoAttack(wksheet.Cells(i, off).Value2 + GetValue(CStr(power(1, k + 1))), wksheet.Cells(j, def).Value2, wksheet.Cells(j, elt).Value2 * CSng(power(1, k + 3)), GetValue(CStr(power(1, k + 4))), GetValue(CStr(power(1, k + 5))), num)
'Test secondary effects
If (power(1, k + 23) And P_SECONDARY) > 0 Then
    off = GetCol(CStr(power(1, k + 14)), wksheet)
    def = GetCol(CStr(power(1, k + 16)), wksheet)
    elt = GetCol(CStr(power(1, k + 21)), wksheet)
    If elt = 0 Then elt = GetCol("None", wksheet)
    eff = DoEffect(wksheet.Cells(i, off).Value2 + GetValue(CStr(power(1, k + 15))), wksheet.Cells(j, def).Value2, wksheet.Cells(j, elt).Value2 * CSng(power(1, k + 17)), GetValue(CStr(power(1, k + 18))))
    'If action always success, secondary effect too
    If (power(1, k + 23) And P_ALWAYS) > 0 Then eff = True
End If
'Check if action always success, if action can have critical success/failure, if action work on dead character
If (power(1, k + 23) And P_ALWAYS) > 0 And att < 1 Then att = 1
If Not (power(1, k + 23) And P_CRITICAL) > 0 And att > 1 Then att = 1
If Not (power(1, k + 23) And P_CRITICAL) > 0 And att < 0.5 Then att = 0.5
If Not (power(1, k + 23) And P_DEAD) > 0 And wksheet.Cells(j, hp).Value2 <= 0 Then att = -1
'Calculate damage
off = GetCol(CStr(power(1, k + 7)), wksheet)
def = GetCol(CStr(power(1, k + 9)), wksheet)
'Test if using a weapon (damage element)
If power(1, k + 20) = "Weapon" Then
    weapon = GetSplitString(0, wksheet.Cells(i, GetCol("Equip", wksheet)))
End If
If Len(weapon) <> 0 Then
    elt = GetCol(GetItemSpecificData(weapon, "Element"), wksheet)
    'only trigger weapon special on hit effect if enabled by power
    If (power(1, k + 23) And P_ONHIT) > 0 Then onhit = GetPowerData(GetItemSpecificData(weapon, "OnHit"))
ElseIf CStr(power(1, k + 20)) = "Weapon" Then
    elt = GetCol("Physical", wksheet)
Else
    elt = GetCol(CStr(power(1, k + 20)), wksheet)
End If
If elt = 0 Then elt = GetCol("None", wksheet)
defstate = 1
If att > -1 Then
    If power(1, k + 12) = "Damage" And power(1, k + 13) = "HP" Then 'use DAMAGE_CALCULATION constant
        'Check target defense status (only apply to hp damage!)
        If GetStatus(j, DEFENSE) Then defstate = DEFENSE_FACTOR
        dmg = Fix(DoDamage(wksheet.Cells(i, off).Value2 + GetValue(CStr(power(1, k + 8))), wksheet.Cells(i, 2).Value2, wksheet.Cells(j, def).Value2, wksheet.Cells(j, 2).Value2, wksheet.Cells(j, elt).Value2 * CSng(power(1, k + 10)) * defstate, CSng(power(1, k + 11))) * att)
    ElseIf power(1, k + 12) = "Boost" And power(1, k + 13) = "HP" Then 'use DAMAGE_CALCULATION constant but not defender level
        dmg = Fix(DoDamage(wksheet.Cells(i, off).Value2 + GetValue(CStr(power(1, k + 8))), wksheet.Cells(i, 2).Value2, wksheet.Cells(j, def).Value2, 0, wksheet.Cells(j, elt).Value2 * CSng(power(1, k + 10)) * defstate, CSng(power(1, k + 11))) * att)
    Else 'do not use DAMAGE_CALCULATION constant for other type of damage/boost!
        dmg = Fix(DoDamage(wksheet.Cells(i, off).Value2 + GetValue(CStr(power(1, k + 8))), wksheet.Cells(i, 2).Value2, wksheet.Cells(j, def).Value2, wksheet.Cells(j, 2).Value2, wksheet.Cells(j, elt).Value2 * CSng(power(1, k + 10)) * defstate, CSng(power(1, k + 11)), 1) * att)
    End If
End If
'Return action result
backcolor = RGB(224, 224, 224)
If att = -1 Then
    Exit Sub
ElseIf att > 0.5 Then
    Success = True
    If power(1, k + 12) = "Damage" Then
        If power(1, k + 13) = "HP" Then
            text = dmg
            fontcolor = RGB(183, 28, 28)
            If att > 1 Then backcolor = RGB(218, 218, 28)
        Else
            text = wksheet.Cells(j, 1).Value2 & "'s " & CStr(power(1, k + 13)) & " is down!"
            fontcolor = RGB(0, 0, 0)
        End If
    ElseIf power(1, k + 12) = "Boost" Then
        If power(1, k + 13) = "HP" Then
            text = dmg
            fontcolor = RGB(118, 255, 3)
        Else
            text = wksheet.Cells(j, 1).Value2 & "'s " & CStr(power(1, k + 13)) & " is up!"
            fontcolor = RGB(0, 0, 0)
        End If
    ElseIf power(1, k + 12) = "Effect" Then
        text = wksheet.Cells(j, 1).Value2 & " is affected by " & CStr(power(1, k + 13)) & "!"
        fontcolor = RGB(0, 0, 0)
    ElseIf power(1, k + 12) = "Death" Then
        text = wksheet.Cells(j, 1).Value2 & " is affected by death effect!"
        fontcolor = RGB(0, 0, 0)
    ElseIf power(1, k + 12) = "Dispel" Then
        text = wksheet.Cells(j, 1).Value2 & "'s effects are cancelled!"
        fontcolor = RGB(0, 0, 0)
    End If
    'show message if effect from weapon on hit is successful
    If silent Then
        If (power(1, k + 23) And P_SECONDARY) > 0 Then
            If eff Then text = wksheet.Cells(j, 1).Value2 & " is affected by " & wname & "!"
        Else
            text = wksheet.Cells(j, 1).Value2 & " is affected by " & wname & "!"
        End If
    End If
ElseIf att > 0 Then
    If (power(1, k + 23) And P_HALVED) > 0 Then
        text = dmg
        fontcolor = RGB(183, 28, 28)
        Success = True
    Else
        text = "Miss"
        fontcolor = RGB(183, 28, 28)
        dmg = 0
        Success = False
    End If
Else
    text = "Miss"
    fontcolor = RGB(183, 28, 28)
    dmg = 0
    Success = False
End If
'Apply main effect
Call ApplyEffect(i, j, dmg, CStr(power(1, k + 12)), CStr(power(1, k + 13)), Success, eff, CStr(power(1, k + 19)))
'If power used in menu show message and exit sub
If menu Then
    If power(1, k + 12) = "Boost" Then
        text = wksheet.Cells(j, 1).Value2 & "'s " & CStr(power(1, k + 13)) & " is " & text & " up!"
    End If
    MsgBox (text)
    Exit Sub
End If
'Descriptive text
'If Not silent Or (silent And success) Then MsgBox (text)
If Not silent And Len(text) <> 0 Then
    With ArenaCombat
        Select Case j
            Case enemy(1): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label2))
            Case enemy(2): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label3))
            Case enemy(3): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label4))
            Case enemy(4): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label5))
            Case enemy(5): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label6))
            Case party(1): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label7))
            Case party(2): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label8))
            Case party(3): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label9))
            Case party(4): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label10))
            Case party(5): Call SetBattleLabel(text, fontcolor, backcolor, IIf(Len(text) > 5, .Label12, .Label11))
        End Select
        If Success And eff Then Call SetBattleLabel(wksheet.Cells(j, 1).Value2 & " is affected by " & CStr(power(1, k + 19)) & "!", RGB(0, 0, 0), RGB(224, 224, 224), .Label12)
    End With
ElseIf silent And Success Then
    Call SetBattleLabel(text, RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
End If
'Apply weapon onHit effect
If Success And Not isEmpty(onhit) Then Call ApplyPower(i, j, onhit, True, weapon)
'Check plot status
If GetStatus(j, STATE_PLOT) And wksheet.Cells(j, hp).Value2 <= 0 Then wksheet.Cells(j, hp).Value2 = 1
End Sub

Sub SetBattleLabel(text As String, fontcolor As Long, backcolor As Long, labelitem As Control)
Dim GlobalCoef As Single
labelitem.Caption = text
labelitem.ForeColor = fontcolor
labelitem.backcolor = backcolor
If labelitem = ArenaCombat.Label12 Then
    GlobalCoef = Application.min(Application.width * 0.99 / ArenaCombat.width, Application.height * 0.99 / ArenaCombat.height, Application.UsableWidth * 1.08 * 1.3333333333333 / 1920)
    labelitem.Left = (336 - Len(text) * 4) * GlobalCoef
    labelitem.width = (Len(text) * 8) * GlobalCoef
End If
labelitem.Visible = True
ArenaCombat.Repaint
'Sanity check for default value
If Battle_Speed < 500 Then Battle_Speed = 1500
Sleep (Battle_Speed)
labelitem.Visible = False
ArenaCombat.Repaint
End Sub

'******************************************************************************
'Default AI script
'******************************************************************************
Function GetDefaultAI(pos As Long) As AIData
Dim a As Long, j As Long, k As Long, chance As Long, val As Long, Target As Long, targetpos As Long, num As Long, basicattack As String, powerlist As String, dailylist As String, name As String, list As String, power As Variant, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
'Offset for reading power data
k = 3
'Get AI parameters if set
j = GetCol("AI-bit", wksheet)
chance = wksheet.Cells(pos, j).Value2
'Get power list
j = GetCol("Powers", wksheet)
powerlist = wksheet.Cells(pos, j).Value2
num = GetSplitSize(powerlist)
If num > -1 Then
    For a = 0 To num
        list = list & GetSplitString(a, powerlist) & "//"
    Next
End If
'Get daily list
j = GetCol("Daily", wksheet)
dailylist = wksheet.Cells(pos, j).Value2
num = GetSplitSize(dailylist)
If num > -1 Then
    For a = 0 To Int(num / 2)
        list = list & GetSplitString(2 * a, dailylist) & "//"
    Next
End If
'Get basic attack
j = GetCol("BasicAttack", wksheet)
basicattack = wksheet.Cells(pos, j).Value2
If Len(basicattack) = 0 Then basicattack = "Attack"
'If basic attack already in power list, remove it
If IsStringInList(basicattack, list) > 0 Then list = RemoveFirstFromString(basicattack, list)
'******************************************************************************
'Select a power and remove it from list or revert to basic attack
PowerSelection:
'First check if someone is in need of healing (under 40% hp) and I have healing power available
name = GetPowerFromList(list, POWERLIST_HEALING)
If Len(name) <> 0 Then
    power = GetPowerData(name)
    'Check for myself first!
    targetpos = GetHealingTarget(power, wksheet, 45, pos, 90)
    If targetpos > 0 Then
        list = RemoveFirstFromString(name, list)
        Target = GetPowerTargetType(power)
        GoTo PowerCheck
    'Check for other allies
    Else
        targetpos = GetHealingTarget(power, wksheet, 40, 0, 70)
        If targetpos > 0 Then
            list = RemoveFirstFromString(name, list)
            Target = GetPowerTargetType(power)
            GoTo PowerCheck
        End If
    End If
End If
'Then check if I have buffs available for myself
name = GetPowerFromList(list, POWERLIST_BUFF)
If Len(name) <> 0 Then
    power = GetPowerData(name)
    targetpos = GetBoostTarget(power, wksheet, pos, 70)
    If targetpos > 0 Then
        list = RemoveFirstFromString(name, list)
        Target = GetPowerTargetType(power)
        GoTo PowerCheck
    End If
End If
'Else choose a random power depending on power weight and AI-bit chance
name = GetRandomPower(list, chance)
If Len(name) <> 0 Then
    list = RemoveFirstFromString(name, list)
'Or revert to basic attack
Else
    name = basicattack
End If
'Get choosen power data and target type
power = GetPowerData(name)
Target = GetPowerTargetType(power)
'******************************************************************************
'Do "smart" targeting and power selection depending on current battle state
targetpos = 0
'Enemy targeting powers (damage/debuff/status)
If Target = P_SINGLE Or Target = P_ENEMY Then
    'Damage
    If power(1, k + 12) = "Damage" And power(1, k + 13) = "HP" Then
        targetpos = GetDamageTarget(power, wksheet)
        'Should always find a target but just in case!
        If targetpos = 0 Then
            name = basicattack
            power = GetPowerData(name)
            Target = GetPowerTargetType(power)
        End If
    'Debuff
    ElseIf power(1, k + 12) = "Damage" And (InStr(1, STATS_STRING, power(1, k + 13)) > 0 Or power(1, k + 13) = "All stats") Then
        targetpos = GetDebuffTarget(power, wksheet)
        If targetpos = 0 Then GoTo PowerSelection
    'Status
    ElseIf power(1, k + 12) = "Effect" And InStr(1, STATUS_STRING, power(1, k + 13)) > 0 Then
        targetpos = GetStatusTarget(power, wksheet)
        If targetpos = 0 Then GoTo PowerSelection
    'Death
    ElseIf power(1, k + 12) = "Death" Then
        targetpos = GetDeathspellTarget(power, wksheet)
        If targetpos = 0 Then GoTo PowerSelection
    'Dispel
    ElseIf power(1, k + 12) = "Dispel" And (InStr(1, STATS_STRING, power(1, k + 13)) > 0 Or power(1, k + 13) = "All stats") Then
        targetpos = GetDispelTarget(power, wksheet)
        If targetpos = 0 Then GoTo PowerSelection
    End If
'Ally targeting powers (heal/buff)
ElseIf Target = P_FRIENDLY Or Target = P_PARTY Then
    If power(1, k + 12) = "Boost" And power(1, k + 13) = "HP" Then
        targetpos = GetHealingTarget(power, wksheet, 60)
        If targetpos = 0 Then GoTo PowerSelection
    ElseIf power(1, k + 12) = "Boost" And (InStr(1, STATS_STRING, power(1, k + 13)) > 0 Or power(1, k + 13) = "All stats") Then
        targetpos = GetBoostTarget(power, wksheet)
        If targetpos = 0 Then GoTo PowerSelection
    End If
'Self targeting powers (heal/buff)
ElseIf Target = P_SELF Then
    If power(1, k + 12) = "Boost" And power(1, k + 13) = "HP" Then
        targetpos = GetHealingTarget(power, wksheet, 65, pos)
        If targetpos = 0 Then GoTo PowerSelection
    ElseIf power(1, k + 12) = "Boost" And (InStr(1, STATS_STRING, power(1, k + 13)) > 0 Or power(1, k + 13) = "All stats") Then
        targetpos = GetBoostTarget(power, wksheet, pos)
        If targetpos = 0 Then GoTo PowerSelection
    End If
End If
'******************************************************************************
'Check for TP/charges and sealed state (select another power if not useable!)
PowerCheck:
If Len(name) <> 0 And IsStringInList(name, powerlist) > 0 Then
    j = GetCol("TP", wksheet)
    val = power(1, k + 6)
    If wksheet.Cells(pos, j).Value2 < val Or (val > 0 And GetStatus(pos, SEALED)) Then
        GoTo PowerSelection
    Else
        wksheet.Cells(pos, j).Value2 = wksheet.Cells(pos, j).Value2 - val
    End If
ElseIf Len(name) <> 0 And IsStringInList(name, dailylist) > 0 Then
    j = GetCol("Daily", wksheet)
    val = GetSplitValue(pos, name, "Daily", wksheet)
    If val < 1 Then
        GoTo PowerSelection
    ElseIf val > 1 Then
        wksheet.Cells(pos, j).Value2 = replace(wksheet.Cells(pos, j).Value2, name & "//" & val & "//", name & "//" & val - 1 & "//")
    Else
        wksheet.Cells(pos, j).Value2 = replace(wksheet.Cells(pos, j).Value2, name & "//" & val & "//", vbNullString)
    End If
End If
'Return selected power, target and data
GetDefaultAI.name = name
GetDefaultAI.data = power
GetDefaultAI.targettype = Target
GetDefaultAI.targetvalue = targetpos
End Function

'******************************************************************************************
'Note about monster/power scripts
'Script can be set in the "Script" column from the "Monster data" or "Power data"
'If True is returned, only actions in this script will be performed by the monster/power
'If False is returned, standard monster AI/power effects will be used in addition to the script
'******************************************************************************************
'Specific AI/Powers scripts (Functions that returns a Boolean)
'Always pass 3 parameters (actor position, target position, worksheet "Battle sheet")
'******************************************************************************************
Function SC_Igglanova(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim a As Long, msheet As Worksheet
SC_Igglanova = False
a = RandomInt(1, 100)
'Sanity check (must be first monster in order!)
If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
j = GetCol("HP", wksheet)
'Spawn xanafalgue with 75% chance and store accumulated xp from killed xanafalgues (use only adjacent slots)
If wksheet.Cells(i + 1, j).Value2 = 0 And a < 75 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is growing a xanafalgue from its body!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 1, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("Xanafalgue", msheet), i + 1, msheet, wksheet, "Xanafalgue1", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 1, 3).Value2
        Call CopyDataObject(GetLine("Xanafalgue", msheet), i + 1, msheet, wksheet, "Xanafalgue1", True, False, True)
    End If
    SC_Igglanova = True
ElseIf wksheet.Cells(i + 2, j).Value2 = 0 And a < 75 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is growing a xanafalgue from its body!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 2, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("Xanafalgue", msheet), i + 2, msheet, wksheet, "Xanafalgue2", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 2, 3).Value2
        Call CopyDataObject(GetLine("Xanafalgue", msheet), i + 2, msheet, wksheet, "Xanafalgue2", True, False, True)
    End If
    SC_Igglanova = True
End If
End Function

Function SC_Gilguenova(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim a As Long, msheet As Worksheet
SC_Gilguenova = False
a = RandomInt(1, 100)
'Sanity check (must be first monster in order!)
If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
j = GetCol("HP", wksheet)
'Spawn gicefalgue with 75% chance and store accumulated xp from killed gicefalgues (use only adjacent slots)
If wksheet.Cells(i + 1, j).Value2 = 0 And a < 75 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is growing a gicefalgue from its body!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 1, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("Gicefalgue", msheet), i + 1, msheet, wksheet, "Gicefalgue1", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 1, 3).Value2
        Call CopyDataObject(GetLine("Gicefalgue", msheet), i + 1, msheet, wksheet, "Gicefalgue1", True, False, True)
    End If
    SC_Gilguenova = True
ElseIf wksheet.Cells(i + 2, j).Value2 = 0 And a < 75 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is growing a gicefalgue from its body!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 2, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("Gicefalgue", msheet), i + 2, msheet, wksheet, "Gicefalgue2", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 2, 3).Value2
        Call CopyDataObject(GetLine("Gicefalgue", msheet), i + 2, msheet, wksheet, "Gicefalgue2", True, False, True)
    End If
    SC_Gilguenova = True
End If
End Function

Function SC_ZolSlug(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim n As Long, msheet As Worksheet
SC_ZolSlug = False
j = GetNumAlive(enemy)
'If exactly 2 zol slugs remaining
If j = 2 Then
    Set msheet = Worksheets("Monster data")
    n = GetCol("Script", wksheet)
    j = GetNextAlive(i)
    'Sanity check to be sure it's a second zol slug that remains
    If i <> j And wksheet.Cells(j, n).Value2 = "SC_ZolSlug" Then
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " and " & wksheet.Cells(j, 1).Value2 & " are fusioning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        'Kill remaining zol slugs and set their xp value to 0
        n = GetCol("HP", wksheet)
        wksheet.Cells(i, 3).Value2 = 0
        wksheet.Cells(j, 3).Value2 = 0
        wksheet.Cells(i, n).Value2 = 0
        wksheet.Cells(j, n).Value2 = 0
        'Create meta slug in first pos and set picture size
        Call CopyDataObject(GetLine("Meta Slug", msheet), GetLine("Enemy", wksheet) + 1, msheet, wksheet, "Meta Slug", False, False, True)
        With ArenaCombat '76*62 (152*124)
            .Image6.Top = 160 - (124 - 96)
            .Image6.Left = 288 - (152 - 96) / 2
            .Image6.height = 124
            .Image6.width = 152
            .Label2.Top = .Image6.Top - 18
            .Label2.Left = .Image6.Left + .Image6.width / 2 - 18
        End With
        SC_ZolSlug = True
    End If
End If
End Function

Function SC_Bladeright(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim n As Long, msheet As Worksheet
SC_Bladeright = False
j = GetNumAlive(enemy)
'If exactly 2 enemies remaining
If j = 2 Then
    Set msheet = Worksheets("Monster data")
    n = GetCol("Script", wksheet)
    j = GetNextAlive(i)
    'Sanity check to be sure it's a hakenleft that remains
    If i <> j And wksheet.Cells(j, n).Value2 = "SC_Hakenleft" Then
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " and " & wksheet.Cells(j, 1).Value2 & " are fusioning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        'Kill both creatures and set their xp value to 0
        n = GetCol("HP", wksheet)
        wksheet.Cells(i, 3).Value2 = 0
        wksheet.Cells(j, 3).Value2 = 0
        wksheet.Cells(i, n).Value2 = 0
        wksheet.Cells(j, n).Value2 = 0
        'Create twinarms in first pos and set picture size
        Call CopyDataObject(GetLine("Twinarms", msheet), GetLine("Enemy", wksheet) + 1, msheet, wksheet, "Twinarms", False, False, True)
        With ArenaCombat '76*62 (152*124)
            .Image6.Top = 160 - (124 - 96)
            .Image6.Left = 288 - (152 - 96) / 2
            .Image6.height = 124
            .Image6.width = 152
            .Label2.Top = .Image6.Top - 18
            .Label2.Left = .Image6.Left + .Image6.width / 2 - 18
        End With
        SC_Bladeright = True
    End If
End If
End Function

Function SC_Hakenleft(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim n As Long, msheet As Worksheet
SC_Hakenleft = False
j = GetNumAlive(enemy)
'If exactly 2 enemies remaining
If j = 2 Then
    Set msheet = Worksheets("Monster data")
    n = GetCol("Script", wksheet)
    j = GetNextAlive(i)
    'Sanity check to be sure it's a bladeright that remains
    If i <> j And wksheet.Cells(j, n).Value2 = "SC_Bladeright" Then
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " and " & wksheet.Cells(j, 1).Value2 & " are fusioning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        'Kill both creatures and set their xp value to 0
        n = GetCol("HP", wksheet)
        wksheet.Cells(i, 3).Value2 = 0
        wksheet.Cells(j, 3).Value2 = 0
        wksheet.Cells(i, n).Value2 = 0
        wksheet.Cells(j, n).Value2 = 0
        'Create twinarms in first pos and set picture size
        Call CopyDataObject(GetLine("Twinarms", msheet), GetLine("Enemy", wksheet) + 1, msheet, wksheet, "Twinarms", False, False, True)
        With ArenaCombat '76*62 (152*124)
            .Image6.Top = 160 - (124 - 96)
            .Image6.Left = 288 - (152 - 96) / 2
            .Image6.height = 124
            .Image6.width = 152
            .Label2.Top = .Image6.Top - 18
            .Label2.Left = .Image6.Left + .Image6.width / 2 - 18
        End With
        SC_Hakenleft = True
    End If
End If
End Function

Function SC_Arthropod(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim n As Long, msheet As Worksheet
SC_Arthropod = False
j = GetNumAlive(enemy)
'If exactly 2 enemies remaining
If j = 2 Then
    Set msheet = Worksheets("Monster data")
    n = GetCol("Script", wksheet)
    j = GetNextAlive(i)
    'Sanity check to be sure it's a wiredine that remains
    If i <> j And wksheet.Cells(j, n).Value2 = "SC_Wiredine" Then
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " and " & wksheet.Cells(j, 1).Value2 & " are fusioning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        'Kill both creatures and set their xp value to 0
        n = GetCol("HP", wksheet)
        wksheet.Cells(i, 3).Value2 = 0
        wksheet.Cells(j, 3).Value2 = 0
        wksheet.Cells(i, n).Value2 = 0
        wksheet.Cells(j, n).Value2 = 0
        'Create lifedeleter in first pos and set picture size
        Call CopyDataObject(GetLine("Lifedeleter", msheet), GetLine("Enemy", wksheet) + 1, msheet, wksheet, "Lifedeleter", False, False, True)
        With ArenaCombat '76*62 (152*124)
            .Image6.Top = 160 - (124 - 96)
            .Image6.Left = 288 - (152 - 96) / 2
            .Image6.height = 124
            .Image6.width = 152
            .Label2.Top = .Image6.Top - 18
            .Label2.Left = .Image6.Left + .Image6.width / 2 - 18
        End With
        SC_Arthropod = True
    End If
End If
End Function

Function SC_Wiredine(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim n As Long, msheet As Worksheet
SC_Wiredine = False
j = GetNumAlive(enemy)
'If exactly 2 enemies remaining
If j = 2 Then
    Set msheet = Worksheets("Monster data")
    n = GetCol("Script", wksheet)
    j = GetNextAlive(i)
    'Sanity check to be sure it's an arthropod that remains
    If i <> j And wksheet.Cells(j, n).Value2 = "SC_Arthropod" Then
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " and " & wksheet.Cells(j, 1).Value2 & " are fusioning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        'Kill both creatures and set their xp value to 0
        n = GetCol("HP", wksheet)
        wksheet.Cells(i, 3).Value2 = 0
        wksheet.Cells(j, 3).Value2 = 0
        wksheet.Cells(i, n).Value2 = 0
        wksheet.Cells(j, n).Value2 = 0
        'Create lifedeleter in first pos and set picture size
        Call CopyDataObject(GetLine("Lifedeleter", msheet), GetLine("Enemy", wksheet) + 1, msheet, wksheet, "Lifedeleter", False, False, True)
        With ArenaCombat '76*62 (152*124)
            .Image6.Top = 160 - (124 - 96)
            .Image6.Left = 288 - (152 - 96) / 2
            .Image6.height = 124
            .Image6.width = 152
            .Label2.Top = .Image6.Top - 18
            .Label2.Left = .Image6.Left + .Image6.width / 2 - 18
        End With
        SC_Wiredine = True
    End If
End If
End Function

Function SC_InfantWorm(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim msheet As Worksheet
SC_InfantWorm = False
j = GetNumAlive(enemy)
'If only 1 infant worm remaining
If j = 1 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is morphing into a sand worm!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    'Kill remaining infant worm and set its xp value to 0
    j = GetCol("HP", wksheet)
    wksheet.Cells(i, 3).Value2 = 0
    wksheet.Cells(i, j).Value2 = 0
    'Create sand worm in first pos and set picture size
    Call CopyDataObject(GetLine("Sand worm", msheet), GetLine("Enemy", wksheet) + 1, msheet, wksheet, "Sand worm", False, False, True)
    With ArenaCombat '64*64 (128*128)
        .Image6.Top = 160 - (128 - 96)
        .Image6.Left = 288 - (128 - 96) / 2
        .Image6.height = 124
        .Image6.width = 152
        .Label2.Top = .Image6.Top - 18
        .Label2.Left = .Image6.Left + .Image6.width / 2 - 18
    End With
    SC_InfantWorm = True
End If
End Function

Function SC_Floatmine(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim a As Long, n As Long, k As Long, isCommand As Boolean
a = RandomInt(1, 100)
SC_Floatmine = True
'Check if there's a commandball in first position and two floatmines
n = GetCol("Script", wksheet)
k = GetLine("Enemy", wksheet) + 1
If wksheet.Cells(k, n).Value2 = "SC_Commandball" And wksheet.Cells(k + 1, n).Value2 = "SC_Floatmine" And wksheet.Cells(k + 2, n).Value2 = "SC_Floatmine" Then isCommand = True
'Detonate with 75% chance if not commanded
If (a < 75 And Not isCommand) Then
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " explode on " & wksheet.Cells(j, 1).Value2, RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    Call ApplyPower(i, j, GetPowerData("Explosion"))
    'Kill floatmine and set its xp value to 0
    n = GetCol("HP", wksheet)
    wksheet.Cells(i, 3).Value2 = 0
    wksheet.Cells(i, n).Value2 = 0
Else
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is waiting!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
End If
End Function

Function SC_Vorpalsphere(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim a As Long
a = RandomInt(1, 100)
SC_Vorpalsphere = True
'Detonate with 75% chance
If a < 75 Then
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " explode on " & wksheet.Cells(j, 1).Value2, RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        Call ApplyPower(i, j, GetPowerData("Cyanicbomb"))
        'Kill vorpalsphere and set its xp value to 0
        j = GetCol("HP", wksheet)
        wksheet.Cells(i, 3).Value2 = 0
        wksheet.Cells(i, j).Value2 = 0
Else
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is waiting!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
End If
End Function

Function SC_Commandball(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim k As Long, n As Long, isCommand As Boolean, msheet As Worksheet
SC_Commandball = False
'Sanity check (must be first monster in order!)
If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
k = GetCol("HP", wksheet)
'Spawn floatmine and store accumulated xp from killed bombs
If wksheet.Cells(i + 1, k).Value2 = 0 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " emits a warning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 1, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("Floatmine", msheet), i + 1, msheet, wksheet, "Floatmine1", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 1, 3).Value2
        Call CopyDataObject(GetLine("Floatmine", msheet), i + 1, msheet, wksheet, "Floatmine1", True, False, True)
    End If
    SC_Commandball = True
ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " emits a warning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 2, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("Floatmine", msheet), i + 2, msheet, wksheet, "Floatmine2", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 2, 3).Value2
        Call CopyDataObject(GetLine("Floatmine", msheet), i + 2, msheet, wksheet, "Floatmine2", True, False, True)
    End If
    SC_Commandball = True
'Make all floatmine detonate on party and set their xp to 0
Else
    'Sanity check
    n = GetCol("Script", wksheet)
    j = GetLine("Enemy", wksheet) + 1
    If wksheet.Cells(j, n).Value2 = "SC_Commandball" And wksheet.Cells(j + 1, n).Value2 = "SC_Floatmine" And wksheet.Cells(j + 2, n).Value2 = "SC_Floatmine" Then isCommand = True
    If Not isCommand Then Exit Sub
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " send a detonation command!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    For j = 1 To party(0)
        If wksheet.Cells(party(j), k).Value2 > 0 Then Call ApplyPower(i, party(j), GetPowerData("Detonation"))
    Next
    wksheet.Cells(i + 1, 3).Value2 = 0
    wksheet.Cells(i + 1, k).Value2 = 0
    wksheet.Cells(i + 2, 3).Value2 = 0
    wksheet.Cells(i + 2, k).Value2 = 0
    SC_Commandball = True
End If
End Function

Function SC_Tower(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim k As Long, msheet As Worksheet
SC_Tower = False
'Sanity check (must be first monster in order!)
If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
k = GetCol("HP", wksheet)
'Spawn floatmine and store accumulated xp from killed bombs
If wksheet.Cells(i + 1, k).Value2 = 0 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " emits a warning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 1, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("Floatmine", msheet), i + 1, msheet, wksheet, "Floatmine1", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 1, 3).Value2
        Call CopyDataObject(GetLine("Floatmine", msheet), i + 1, msheet, wksheet, "Floatmine1", True, False, True)
    End If
    SC_Tower = True
ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " emits a warning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 2, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("Floatmine", msheet), i + 2, msheet, wksheet, "Floatmine2", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 2, 3).Value2
        Call CopyDataObject(GetLine("Floatmine", msheet), i + 2, msheet, wksheet, "Floatmine2", True, False, True)
    End If
    SC_Tower = True
End If
End Function

Function SC_Craytube(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim k As Long, n As Long, isCommand As Boolean, msheet As Worksheet
SC_Craytube = False
'Sanity check (must be first monster in order!)
If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
k = GetCol("HP", wksheet)
'Spawn satminion and store accumulated xp from killed one
If wksheet.Cells(i + 1, k).Value2 = 0 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " emits a warning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 1, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("SatMinion", msheet), i + 1, msheet, wksheet, "SatMinion1", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 1, 3).Value2
        Call CopyDataObject(GetLine("SatMinion", msheet), i + 1, msheet, wksheet, "SatMinion1", True, False, True)
    End If
    SC_Craytube = True
ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " emits a warning!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    If wksheet.Cells(i + 2, 1).Value2 = vbNullString Then
        'add a new creature
        Call CopyDataObject(GetLine("SatMinion", msheet), i + 2, msheet, wksheet, "SatMinion2", False, False, True)
    Else
        'copy over previous creature
        ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 2, 3).Value2
        Call CopyDataObject(GetLine("SatMinion", msheet), i + 2, msheet, wksheet, "SatMinion2", True, False, True)
    End If
    SC_Craytube = True
'Use charge canon
Else
    'Sanity check
    n = GetCol("Script", wksheet)
    j = GetLine("Enemy", wksheet) + 1
    If wksheet.Cells(j, n).Value2 = "SC_Craytube" And InStr(1, wksheet.Cells(j + 1, 1).Value2, "SatMinion") And InStr(1, wksheet.Cells(j + 1, 1).Value2, "SatMinion") Then isCommand = True
    If Not isCommand Then Exit Sub
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is using his charge cannon!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    For j = 1 To party(0)
        If wksheet.Cells(party(j), k).Value2 > 0 Then Call ApplyPower(i, party(j), GetPowerData("ChargeCanon"))
    Next
    SC_Craytube = True
End If
End Function

Function SC_Juza(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim a As Long
SC_Juza = False
j = GetHPPercent(i, wksheet)
'If under 25% hp remaining
If j <= 25 And RandomInt(1, 100) <= 70 Then
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is using Forceflash on the party!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    j = GetCol("HP", wksheet)
    For a = 1 To party(0)
        If wksheet.Cells(party(a), j).Value2 > 0 Then Call ApplyPower(i, party(a), GetPowerData("Forceflash"))
    Next
    SC_Juza = True
End If
End Function

Function SC_Zio(i As Long, j As Long, wksheet As Worksheet) As Boolean
SC_Zio = False
'If magic barrier is active
If wksheet.Cells(i, GetCol("For", wksheet)).Value2 >= 255 Then
    If GetStatus(i, STATE_SCRIPT_2) Then
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is using Black energy wave against " & wksheet.Cells(j, 1).Value2, RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        Call ApplyPower(i, j, GetPowerData("Black wave (powered)"))
    Else
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is calling upon the powers of Dark Force!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        Call ApplyStatus(i, STATE_SCRIPT_2)
    End If
    SC_Zio = True
'Cast magic barrier once
ElseIf Not GetStatus(i, STATE_SCRIPT_1) Then
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is casting his Magic barrier!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    wksheet.Cells(i, GetCol("E-Agi", wksheet)).Value2 = 0
    Call ApplyPower(i, i, GetPowerData("Magic barrier"))
    Call ApplyStatus(i, STATE_SCRIPT_1)
    SC_Zio = True
End If
End Function

Function SC_Xeathoul(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim n As Long, k As Long
SC_Xeathoul = False
j = GetNumAlive(enemy)
'If exactly 3 enemies remaining and not already combined attack
If j = 3 And Not GetStatus(i, STATE_SCRIPT_1) Then
    n = GetCol("Script", wksheet)
    j = GetNextAlive(i)
    k = GetNextAlive(j)
    'Sanity check to be sure there's 3 Xe-a-thoul
    If i <> j And j <> k And i <> k And wksheet.Cells(i, n).Value2 = "SC_Xeathoul" And wksheet.Cells(j, n).Value2 = "SC_Xeathoul" And wksheet.Cells(k, n).Value2 = "SC_Xeathoul" Then
        Call SetBattleLabel("Xe-A-Thoul are combining their power in a thunderblast attack!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        'mark others as acted for this round!
        Call ApplyStatus(j, STATE_SCRIPT_1)
        Call ApplyStatus(k, STATE_SCRIPT_1)
        'apply power
        n = GetCol("HP", wksheet)
        For j = 1 To party(0)
            If wksheet.Cells(party(j), n).Value2 > 0 Then Call ApplyPower(i, party(j), GetPowerData("Thunderblast"))
        Next
        SC_Xeathoul = True
    End If
'remove acted status for next round
ElseIf j = 3 Then
    Call RemoveStatus(i, STATE_SCRIPT_1)
    SC_Xeathoul = True
End If
End Function

Function SC_Lashiec(i As Long, j As Long, wksheet As Worksheet) As Boolean
SC_Lashiec = False
If Not GetStatus(i, STATE_SCRIPT_1) Then
    j = GetHPPercent(i, wksheet)
    'If under 25% hp remaining
    If j <= 25 Then
        Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is using Reinforce on himself!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
        Call ApplyPower(i, i, GetPowerData("Reinforce"))
        Call ApplyStatus(i, STATE_SCRIPT_1)
        SC_Lashiec = True
    End If
End If
End Function

Function SC_PDarknessI(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim msheet As Worksheet
SC_PDarknessI = False
Call ApplyStatus(i, STATE_PLOT)
j = GetHPPercent(i, wksheet)
'If down to 10% hp start next transformation
If j <= 10 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is taking a new form!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    Call CopyDataObject(GetLine("Profound Darkness II", msheet), i, msheet, wksheet, "Profound Darkness II", True, False, True)
    SC_PDarknessI = True
End If
End Function

Function SC_PDarknessII(i As Long, j As Long, wksheet As Worksheet) As Boolean
Dim msheet As Worksheet
SC_PDarknessII = False
Call ApplyStatus(i, STATE_PLOT)
j = GetHPPercent(i, wksheet)
'If down to 10% hp start next transformation
If j <= 10 Then
    Set msheet = Worksheets("Monster data")
    Call SetBattleLabel(wksheet.Cells(i, 1).Value2 & " is taking a new form!", RGB(0, 0, 0), RGB(224, 224, 224), ArenaCombat.Label12)
    Call CopyDataObject(GetLine("Profound Darkness III", msheet), i, msheet, wksheet, "Profound Darkness III", True, False, True)
    SC_PDarknessII = True
End If
End Function

Function SC_Ryuka(i As Long, j As Long, wksheet As Worksheet) As Boolean
j = i
SC_Ryuka = True
If Not WorldInitialized Then Exit Function
Set wksheet = Worksheets("Gameworld")
Call MovePlayer(StartingRow, StartingCol, wksheet)
MsgBox ("Party was sent back to starting town!")
End Function

'******************************************************************************************
'Note about game world scripts
'Script can be set in the "script" line from the "World data" maps for NPC [N] and Boss [B]
'In the case of a NPC [N], script will fire on interacting
'In the case of a Boss [B], script will fire only if party is victorious
'To fire a script before an encounter, set it in the script column in "Encounter data"
'******************************************************************************************
'Generic Game scripts (Sub), may be used multiple time by changing value variable
'Always pass 2 parameters (string value, tile location as range) except if called directly
'Script is performed if specified by some tiles ([B],[O],[N])
'(to advance story, increase WorldLevel variable, start cutscenes, etc...)
'[SC_GenericDial]: Value=DialogRef//NumofLines//
'[SC_GenericVar]: Value=DialogRef//NumofLines//Value//Variable//
'[SC_GenericItem]: Value=DialogRef//NumofLines//Itemref//
'[SC_GenericConditional]: Value=DialogRef//NumofLines//ConditionalExpression//
'[SC_CheckToPass]: Value=DialogRef//NumofLines//ConditionalExpression//
'ConditionalExpression: VarOperatorVal (Var=vbnullstring for WorldLevel variable)
'******************************************************************************************
'Play a dialog
Sub SC_GenericDial(value As String, rRng As Range)
Dim line As Long, val() As String, data As Variant
On Error GoTo ErrorCheck
val = split(value, "//")
data = ParseScript
'Play dialog
line = GetDialogLine(data, CStr(val(0)))
Call PlayDialog(data, line + 1, line + CLng(val(1)))
Exit Sub
'Error check
ErrorCheck:
MsgBox ("Error in script SC_GenericDial, passed variable: " & value)
End Sub

'Play a dialog and set a variable (if val(3) is empty sets WorldLevel variable!)
Sub SC_GenericVar(value As String, rRng As Range)
Dim line As Long, val() As String, data As Variant
On Error GoTo ErrorCheck
val = split(value, "//")
data = ParseScript
'Play dialog
line = GetDialogLine(data, CStr(val(0)))
Call PlayDialog(data, line + 1, line + CLng(val(1)))
'Adjust variable
Call SetGameVariable(CStr(val(3)), CLng(val(2)))
Exit Sub
'Error check
ErrorCheck:
MsgBox ("Error in script SC_GenericVar, passed variable: " & value)
End Sub

'Play a dialog and add an item to party inventory
Sub SC_GenericItem(value As String, rRng As Range)
Dim line As Long, val() As String, data As Variant
On Error GoTo ErrorCheck
val = split(value, "//")
data = ParseScript
'Play dialog
line = GetDialogLine(data, CStr(val(0)))
Call PlayDialog(data, line + 1, line + CLng(val(1)))
'Add item
Call AddItemToInventory(CStr(val(2)))
Exit Sub
'Error check
ErrorCheck:
MsgBox ("Error in script SC_GenericItem, passed variable: " & value)
End Sub

'Play a dialog if condition are met
Sub SC_GenericConditional(value As String, rRng As Range)
Dim line As Long, val() As String, data As Variant
On Error GoTo ErrorCheck
val = split(value, "//")
data = ParseScript
If SC_CheckCondition(CStr(val(2))) Then
    line = GetDialogLine(data, CStr(val(0)))
    Call PlayDialog(data, line + 1, line + CLng(val(1)))
End If
Exit Sub
'Error check
ErrorCheck:
MsgBox ("Error in script SC_GenericConditional, passed variable: " & value)
End Sub

'Play a dialog if condition not met, otherwise erase calling tile
Sub SC_CheckToPass(value As String, rRng As Range)
Dim line As Long, val() As String, data As Variant
On Error GoTo ErrorCheck
val = split(value, "//")
data = ParseScript
If SC_CheckCondition(CStr(val(2))) Then
    line = GetDialogLine(data, CStr(val(0)))
    Call PlayDialog(data, line + 1, line + CLng(val(1)))
Else
    Call EraseTile(rRng, True)
End If
Exit Sub
'Error check
ErrorCheck:
MsgBox ("Error in script SC_CheckToPass, passed variable: " & value)
End Sub

'Check a condition from a string
Function SC_CheckCondition(cond As String) As Boolean
Dim operator As String, val() As String, text As Variant, op() As Variant
On Error GoTo ErrorCheck
op = Array("<=", ">=", "<>", "<", ">", "=")
SC_CheckCondition = False
'Get type of condition
For Each text In op
    'operator found
    If InStr(1, cond, CStr(text)) > 0 Then
        operator = CStr(text)
        val = split(cond, operator)
        Exit For
    End If
Next
Select Case operator
    Case "<=": SC_CheckCondition = GetGameVariable(CStr(val(0))) <= CLng(val(1))
    Case ">=": SC_CheckCondition = GetGameVariable(CStr(val(0))) >= CLng(val(1))
    Case "<>": SC_CheckCondition = GetGameVariable(CStr(val(0))) <> CLng(val(1))
    Case "<": SC_CheckCondition = GetGameVariable(CStr(val(0))) < CLng(val(1))
    Case ">": SC_CheckCondition = GetGameVariable(CStr(val(0))) > CLng(val(1))
    Case "=": SC_CheckCondition = GetGameVariable(CStr(val(0))) = CLng(val(1))
End Select
Exit Function
'Error check
ErrorCheck:
MsgBox ("Error in script SC_CheckToPass, passed variable: " & cond)
End Function

'WL=1 start
'WL=2 talked to principal
'WL=3 beaten Igglanova
'WL=4 talked to principal
'******************************************************************************************
'Specific Game scripts (Sub)
'Always pass 2 parameters (string value, tile location as range) except if called directly
'Script is performed if specified by some tiles ([B],[O],[N])
'(to advance story, increase WorldLevel variable, start cutscenes, etc...)
'******************************************************************************************
Sub SC_Intro()
Dim a As Long, line As Long, data As Variant
data = ParseScript
If WorldLevel < 1 Then
    Load ArenaCutscene
    With ArenaCutscene
        .TextBox1.Visible = False
        For a = 1 To 4
            Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_0-" & a & ".png", .Image2)
            .show
        Next
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_0-5.png", .Image2)
        line = GetDialogLine(data, "[Intro]")
        .TextBox1.Visible = True
        For a = line + 1 To line + 6
            .TextBox1.value = CStr(data(a))
            .show
        Next
        Call ClearCutscene(True, True)
        .TextBox1.Visible = False
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_0-6.png", .Image2)
        .show
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Main.png", .Image2)
        .show
    End With
    Unload ArenaCutscene
    line = GetDialogLine(data, "[Cutscene_0]")
    Call PlayDialog(data, line + 1, line + 10)
    Load ArenaCutscene
    With ArenaCutscene
        .TextBox1.Visible = False
        For a = 7 To 8
            Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_0-" & a & ".png", .Image2)
            .show
        Next
    End With
    Unload ArenaCutscene
    WorldLevel = 1
Else
    line = GetDialogLine(data, "[Oops]")
    Call PlayDialog(data, line + 1, line + 1)
End If
End Sub

Sub SC_Alys(value As String, rRng As Range)
Dim line As Long, data As Variant
data = ParseScript
line = GetDialogLine(data, "[Found_Alys]")
Call PlayDialog(ParseScript, line + 1, line + 3)
Call AddPartyMember("Alys", 2465)
Call EraseTile(rRng, True)
End Sub

Sub SC_Principal(value As String, rRng As Range)
Dim line As Long, data As Variant
data = ParseScript
If WorldLevel < 2 Then
    Load ArenaCutscene
    With ArenaCutscene
        line = GetDialogLine(data, "[Meet_principal]")
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_1-1.png", .Image3, False)
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_1-2.png", .Image10, True)
        Call PlayDialog(data, line + 1, line + 2, True)
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_1-3.png", .Image5, True)
        Call PlayDialog(data, line + 3, line + 5, True)
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_1-4.png", .Image9, True)
        Call PlayDialog(data, line + 6, line + 6, True)
    End With
    Unload ArenaCutscene
    WorldLevel = 2
    line = GetDialogLine(data, "[Alys_suscpicious]")
    Call PlayDialog(data, line + 1, line + 5)
ElseIf WorldLevel < 3 Then
    line = GetDialogLine(data, "[Principal_wait]")
    Call PlayDialog(data, line + 1, line + 1)
ElseIf WorldLevel < 4 Then
    line = GetDialogLine(data, "[Principal_explains]")
    Call PlayDialog(data, line + 1, line + 5)
    Load ArenaCutscene
    With ArenaCutscene
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_3-1.png", .Image3, False)
        Call PlayDialog(data, line + 6, line + 15, True)
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_3-2.png", .Image3, False)
        Call PlayDialog(data, line + 16, line + 22, True)
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_3-3.png", .Image8, False)
        Call PlayDialog(data, line + 23, line + 28, True)
        Call ClearCutscene(True, False)
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_3-4.png", .Image4, False)
        Call PlayDialog(data, line + 29, line + 32, True)
    End With
    Unload ArenaCutscene
    WorldLevel = 4
    Call ApplyXP(0, 300, False, 0, True)
Else
    line = GetDialogLine(data, "[Principal_after]")
    Call PlayDialog(data, line + 1, line + 1)
End If
End Sub

Sub SC_Hahn(value As String, rRng As Range)
Dim line As Long, data As Variant
data = ParseScript
If WorldLevel < 2 Then
    line = GetDialogLine(data, "[Hahn_mumble]")
    Call PlayDialog(data, line + 1, line + 2)
Else
    Load ArenaCutscene
    With ArenaCutscene
        line = GetDialogLine(data, "[Hahn_join]")
        Call PlayDialog(data, line + 1, line + 4)
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_2-1.png", .Image4, False)
        Call PlayDialog(data, line + 5, line + 15, True)
        Call AddCutsceneImage("E:\Download\RPG art\ConsoleRPG\Cutscenes\Cutscene_2-2.png", .Image4, False)
        Call PlayDialog(data, line + 16, line + 21, True)
    End With
    Unload ArenaCutscene
    Call AddPartyMember("Hahn")
    Call EraseTile(rRng, True)
    Call ApplyXP(0, 100, False, 0, True)
End If
End Sub

