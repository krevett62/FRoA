VERSION 5.00
Begin {C62A69F0-16DC-11CE-9E98-00AA00574A4F} ArenaCombat 
   Caption         =   "Battle"
   ClientHeight    =   9585.001
   ClientLeft      =   45
   ClientTop       =   375
   ClientWidth     =   13365
   OleObjectBlob   =   "ArenaCombat.frx":0000
   StartUpPosition =   1  'CenterOwner
End
Attribute VB_Name = "ArenaCombat"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
Option Explicit
Dim partySurprised As Boolean, monsterSurprised As Boolean, pictureLoaded As Boolean
'Constants
Private Const FLEE_DIFFICULTY As Long = 35 'Higher makes it harder to flee battles
Private Const PARTY_SURPRISED As Long = 10 'Higher gets party surprised more often
Private Const MONSTER_SURPRISED As Long = 90 'Lower gets monster surprised more often
Private Const SPRITE_RATIO As Single = 2# 'Lower to use higher resolution sprites (see AdjustPictureSize function)
'Sample sprite sizes to use with SPRITE_RATIO = 2 (to extrapolate a custom ratio for larger images use 2 * reference below / picture size)
'Small creatures are about 25-45*25-55 pixels
'Standard humanoids are about 30-35*50-55 pixels
'Wide creatures are about 65-80*40-55 pixels
'Tall creature are about 45-55*70-80 pixels
'Large creatures are about 80-100*80-100 pixels
'Dark force is about 320*120 pixels
'Profound darkness is about 320*170 pixels

'******************************************************************************
'General functions
'******************************************************************************
Private Sub GetCharDescription(pos As Long, name As String, itemtext As Control, itempic As Control)
Dim a As Long, i As Long, j As Long, k As Long, pic As String, text As String, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
If pos > 0 Then
    'List characters stats (with all modifiers)
    i = GetCol("HP", wksheet)
    j = GetCol("HPmax", wksheet)
    For a = 0 To 1
        text = text & wksheet.Cells(1, a + i).Value2 & ": " & wksheet.Cells(pos, a + i).Value2 & "/" & wksheet.Cells(pos, a + j).Value2 & Chr(10)
    Next
    text = text & GetStatusDescription(pos)
    itemtext.value = text
    'Load only once for party characters
    If Not pictureLoaded Then
        k = GetCol("Picture", wksheet)
        pic = GetFilePath(wksheet.Cells(pos, k).Value2, "pictures\")
        'If Len(pic) <> 0 Then itempic.picture = LoadPictureGDI(pic)
        If Len(pic) <> 0 Then itempic.picture = LoadPictureTransparent(pic)
        itempic.ControlTipText = name
    End If
End If
End Sub

Private Function GetRandomBackground() As String
Dim a As Long, path As String
a = RandomInt(1, 24)
path = "E:\Download\RPG art\ConsoleRPG\Backgrounds\"
Select Case a
    Case 1: path = path & "Academy.png"
    Case 2: path = path & "Beach.png"
    Case 3: path = path & "Bioplant.png"
    Case 4: path = path & "Birthvalley.png"
    Case 5: path = path & "Carnivoroustree.png"
    Case 6: path = path & "Computer.png"
    Case 7: path = path & "Desert.png"
    Case 8: path = path & "Dezolis.png"
    Case 9: path = path & "Edge.png"
    Case 10: path = path & "Entrance.png"
    Case 11: path = path & "Forest.png"
    Case 12: path = path & "Garubektower.png"
    Case 13: path = path & "Guardtower.png"
    Case 14: path = path & "Ladeatower.png"
    Case 15: path = path & "Mountains.png"
    Case 16: path = path & "Passageway.png"
    Case 17: path = path & "Plains.png"
    Case 18: path = path & "Rykros.png"
    Case 19: path = path & "Valleymaze.png"
    Case 20: path = path & "Warehouse.png"
    Case 21: path = path & "Wreckage.png"
    Case 22: path = path & "Ziobattle.png"
    Case 23: path = path & "Ziofort.png"
    Case 24: path = path & "Zombietown.png"
End Select
GetRandomBackground = GetFilePath(path, "backgrounds\")
End Function

Private Sub AdjustPictureSize(imagepath As String, itempic As Control, labelname As Control, labelstat As Control, Optional size As Single = SPRITE_RATIO)
Dim pic As Object, width As Long, height As Long, delta As Long
If Len(imagepath) <> 0 Then
    Set pic = CreateObject("WIA.ImageFile")
    pic.LoadFile imagepath
    With itempic
        'Resize userform pictures and move them to avoid overlapping
        'Can support 5 sprites (up 50px wide), 3 sprites (up to 100px wide), or only 1 sprite if wider with SPRITE_RATIO = 2
        If size = 0 Then size = SPRITE_RATIO
        width = Application.min(size * pic.width, 512)
        height = Application.min(size * pic.height, 256)
        delta = (width - .width) / 2
        If delta > 16 Then
            If InStr(1, "Image7Image9", .name) > 0 Then
                delta = 3 * delta - 32
            ElseIf InStr(1, "Image8Image10", .name) > 0 Then
                delta = 32 - delta
            End If
        End If
        'Adjust picture size
        .Top = Application.max(.Top - (height - .height), 18)
        .Left = .Left - delta
        .height = height
        .width = width
        labelname.Top = .Top - 30 'labelname.height
        labelname.Left = .Left + .width / 2 - 50 'labelname.width
        labelstat.Top = .Top - 18 'labelstat.height
        labelstat.Left = .Left + .width / 2 - 24 'labelstat.width
    End With
    Set pic = Nothing
End If
End Sub

Private Sub GetMonsterDescription(pos As Long, name As String, itempic As Control, labelname As Control, labelstat As Control)
Dim i As Long, k As Long, pic As String, text As String, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
If pos > 0 Then
    'Get monster pic (must always check for dead monsters)
    i = GetCol("HP", wksheet)
    k = GetCol("Picture", wksheet)
    If wksheet.Cells(pos, i).Value2 > 0 Then
        pic = GetFilePath(wksheet.Cells(pos, k).Value2, "pictures\")
        'Adjust picture size only once!
        If Not pictureLoaded Then Call AdjustPictureSize(pic, itempic, labelname, labelstat, wksheet.Cells(pos, k + 1).Value2)
        'If Len(pic) <> 0 Then itempic.picture = LoadPictureGDI(pic)
        If Len(pic) <> 0 Then itempic.picture = LoadPictureTransparent(pic)
        If DebugMode Then
            text = name
            text = text & "-HP: " & wksheet.Cells(pos, i).Value2 & "/" & wksheet.Cells(pos, i + 2).Value2
            text = text & "-TP: " & wksheet.Cells(pos, i + 1).Value2 & "/" & wksheet.Cells(pos, i + 3).Value2
        Else
            text = name
        End If
        itempic.ControlTipText = text
        itempic.Visible = True
        labelname.Caption = name
        labelname.Visible = True
    Else
        itempic.picture = Nothing
        itempic.ControlTipText = vbNullString
        labelname.Caption = vbNullString
        labelname.Visible = False
    End If
End If
End Sub

Private Function GetStatusDescription(pos As Long) As String
Dim i As Long, j As Long, state As Long, text As String, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
i = GetCol("Status", wksheet)
state = wksheet.Cells(pos, i).Value2
i = GetCol("HP", wksheet)
j = GetCol("HPmax", wksheet)
If state And POISON Then text = text & "[P]"
If state And PARALYSIS Then text = text & "[Z]"
If state And ASLEEP Then text = text & "[S]"
If state And SEALED Then text = text & "[X]"
If wksheet.Cells(pos, i).Value2 <= 0 Then text = "Dead"
GetStatusDescription = text
End Function

Private Sub UpdateStats()
Dim a As Long, num As Long, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
'Reset public variables!!
Erase party()
Erase enemy()
'Get party/enemy sizes and position for everyone on the bsheet
num = GetLine("Party", wksheet)
If IsTrueMap Then
    party(0) = Application.min(GetSize("Party", wksheet), IIf(CurrentPartySize < 1, MAX_PARTY_SIZE, CurrentPartySize))
Else
    party(0) = Application.min(GetSize("Party", wksheet), MAX_PARTY_SIZE)
End If
For a = 1 To party(0)
    party(a) = num + a
Next
num = GetLine("Enemy", wksheet)
enemy(0) = Application.min(GetSize("Enemy", wksheet), MAX_ENEMY_SIZE)
For a = 1 To enemy(0)
    enemy(a) = num + a
Next
'Update pictures and stats for party
If party(0) > 0 Then Call GetCharDescription(party(1), wksheet.Cells(party(1), 1).Value2, TextBox1, Image1)
If party(0) > 1 Then Call GetCharDescription(party(2), wksheet.Cells(party(2), 1).Value2, TextBox2, Image2) Else Image2.Visible = False
If party(0) > 2 Then Call GetCharDescription(party(3), wksheet.Cells(party(3), 1).Value2, TextBox3, Image3) Else Image3.Visible = False
If party(0) > 3 Then Call GetCharDescription(party(4), wksheet.Cells(party(4), 1).Value2, TextBox4, Image4) Else Image4.Visible = False
If party(0) > 4 Then Call GetCharDescription(party(5), wksheet.Cells(party(5), 1).Value2, TextBox5, Image5) Else Image5.Visible = False
'Update pictures for enemy
If enemy(0) > 0 Then Call GetMonsterDescription(enemy(1), wksheet.Cells(enemy(1), 1).Value2, Image6, Label13, Label2) Else Image6.Visible = False
If enemy(0) > 1 Then Call GetMonsterDescription(enemy(2), wksheet.Cells(enemy(2), 1).Value2, Image7, Label14, Label3) Else Image7.Visible = False
If enemy(0) > 2 Then Call GetMonsterDescription(enemy(3), wksheet.Cells(enemy(3), 1).Value2, Image8, Label15, Label4) Else Image8.Visible = False
If enemy(0) > 3 Then Call GetMonsterDescription(enemy(4), wksheet.Cells(enemy(4), 1).Value2, Image9, Label16, Label5) Else Image9.Visible = False
If enemy(0) > 4 Then Call GetMonsterDescription(enemy(5), wksheet.Cells(enemy(5), 1).Value2, Image10, Label17, Label6) Else Image10.Visible = False
End Sub

Private Sub AddPowerByType(itembox As Control, powername As String, Optional state As Long = 0)
If state = 0 Then
    itembox.AddItem (powername)
ElseIf (GetPowerSpecificData(powername, "OptBit") And state) > 0 Then
    itembox.AddItem (powername)
End If
End Sub

'******************************************************************************
'Main combat routine
'******************************************************************************
Private Sub DoRound()
Dim i As Long, j As Long, k As Long, m As Long, n As Long, rand As Long, val As Long, powerlist As String, powername As String, usedlist As String, script As String, pow As AIData, wksheet As Worksheet
Dim actor As Long, Target As Long, state As Long, power As Variant
Dim nb As Long, a As Long, b As Long, c As Long, pos As Long
Dim init() As Variant, temp() As Variant
'******************************************************************************
'Disable buttons to show round is running!
'******************************************************************************
Call SetButtons(False)
'******************************************************************************
'Initiative
'******************************************************************************
Set wksheet = Worksheets("Battle sheet")
ReDim init(6, 1 To party(0) + enemy(0))
ReDim temp(6, 1 To party(0) + enemy(0))
m = GetCol("Agi", wksheet)
'copie des noms/init/agi/niv dans un tableau
For n = 1 To party(0)
    If wksheet.Cells(party(n), m).value > val Then val = wksheet.Cells(party(n), m).value
    init(0, n) = wksheet.Cells(party(n), 1).value
    init(1, n) = wksheet.Cells(party(n), m).value
    init(2, n) = wksheet.Cells(party(n), m).value
    init(3, n) = wksheet.Cells(party(n), 2).value
    'Mark is party and store pos from sheet
    init(5, n) = n
    init(6, n) = party(n)
Next
For n = 1 To enemy(0)
    If wksheet.Cells(enemy(n), m).value > val Then val = wksheet.Cells(enemy(n), m).value
    init(0, n + party(0)) = wksheet.Cells(enemy(n), 1).value
    init(1, n + party(0)) = wksheet.Cells(enemy(n), m).value
    init(2, n + party(0)) = wksheet.Cells(enemy(n), m).value
    init(3, n + party(0)) = wksheet.Cells(enemy(n), 2).value
    'Mark is enemy and store pos from sheet
    init(5, n + party(0)) = 0
    init(6, n + party(0)) = enemy(n)
Next
'roll for init for each char
val = val / 2
For n = 1 To party(0) + enemy(0)
    rand = RandomInt(1, val)
    init(1, n) = init(1, n) + rand
Next
'tri du tableau (ordre décroissant)
nb = UBound(init, 2)
temp = init
Tri:
Erase init
ReDim init(6, 1 To party(0) + enemy(0))
For a = 1 To nb
    pos = 1
    For b = 1 To nb
        If temp(1, a) < temp(1, b) And a <> b Then
            pos = pos + 1
        ElseIf temp(1, a) = temp(1, b) And temp(2, a) < temp(2, b) And a <> b Then
            pos = pos + 1
        ElseIf temp(1, a) = temp(1, b) And temp(2, a) = temp(2, b) And temp(3, a) < temp(3, b) And a <> b Then
            pos = pos + 1
        ElseIf temp(1, a) = temp(1, b) And temp(2, a) = temp(2, b) And temp(3, a) = temp(3, b) And temp(4, a) < temp(4, b) And a <> b Then
            pos = pos + 1
        ElseIf temp(1, a) = temp(1, b) And temp(2, a) = temp(2, b) And temp(3, a) = temp(3, b) And temp(4, a) = temp(4, b) And a <> b Then
            If RandomRoll(1, 100, 0) <= 50 Then
                temp(4, b) = temp(4, b) + 1
            Else
                temp(4, a) = temp(4, a) + 1
            End If
            GoTo Tri
        End If
    Next
    If Len(init(0, pos)) = 0 Then
        init(0, pos) = temp(0, a) 'name
        init(1, pos) = temp(1, a) 'init
        init(2, pos) = temp(2, a) 'agi
        init(3, pos) = temp(3, a) 'lvl
        init(4, pos) = temp(4, a) 'tie value
        init(5, pos) = temp(5, a) 'party/enemy marker
        init(6, pos) = temp(6, a) 'pos on battle sheet
    End If
Next
'******************************************************************************
'Round actions
'******************************************************************************
Load ArenaAction
i = GetCol("HP", wksheet)
j = GetCol("Powers", wksheet)
k = GetCol("Daily", wksheet)
m = GetCol("Status", wksheet)
b = GetCol("Equip", wksheet)
c = GetLine("Campaign", wksheet)
For n = 1 To party(0) + enemy(0)
    'Test if a side has lost the battle
    If GetNumAlive(party) = 0 Then
        Call EndBattle(False)
        Exit Sub
    End If
    If GetNumAlive(enemy) = 0 Then
        Call EndBattle(True)
        Exit Sub
    End If
    'Test poisoned status
    state = wksheet.Cells(init(6, n), m).Value2
    If wksheet.Cells(init(6, n), i).Value2 > 0 And (state And POISON) > 0 Then
        val = 1 + Fix(wksheet.Cells(init(6, n), 2).Value2 / 4)
        MsgBox (init(0, n) & " is suffering " & val & " damage from poison!")
        Call ApplyDamage(CLng(init(6, n)), val, i, 0)
        Call UpdateStats
    End If
    'Test hp/status of current character before taking an action
    If wksheet.Cells(init(6, n), i).Value2 > 0 And Not (state And PARALYSIS) > 0 And Not (state And ASLEEP) > 0 Then
        If init(5, n) > 0 And Not partySurprised Then  'Party members
            With ArenaAction
                .ComboBox1.Clear
                .ComboBox2.Clear
                .Caption = "Choose Action and Target for " & init(0, n)
                .Label4.Caption = init(6, n)
                .Label5.Caption = init(0, n)
                'Add enemy targets
                For a = 1 To enemy(0)
                    If wksheet.Cells(enemy(a), i).Value2 > 0 Then .ComboBox2.AddItem (wksheet.Cells(enemy(a), 1).Value2)
                Next
                'No more targets (sanity check in fact should never happen here)!
                If .ComboBox2.ListCount = 0 Then
                    Call EndBattle(True)
                    Exit Sub
                End If
                'Add party targets
                For a = 1 To party(0)
                    .ComboBox2.AddItem (wksheet.Cells(party(a), 1).Value2)
                Next
                'Add basic actions (check if character is equipped with a weapon!)
                If CLng(GetItemSpecificData(GetSplitString(0, wksheet.Cells(init(6, n), b).Value2), "Slot")) = 1 Then
                    If CLng(GetItemSpecificData(GetSplitString(0, wksheet.Cells(init(6, n), b).Value2), "BitField")) And W_MULTITARGET Then
                        .ComboBox1.AddItem ("Multi attack")
                        .ComboBox1.value = "Multi attack"
                    Else
                        .ComboBox1.AddItem ("Attack")
                        .ComboBox1.value = "Attack"
                    End If
                End If
                .ComboBox1.AddItem ("Defense")
                If Len(.ComboBox1.value) = 0 Then .ComboBox1.value = "Defense"
                'Standard powers
                a = 0
                powerlist = wksheet.Cells(init(6, n), j).Value2
                powername = GetSplitString(a, powerlist)
                While Len(powername) <> 0
                    a = a + 1
                    Call AddPowerByType(.ComboBox1, powername, P_BATTLE)
                    powername = GetSplitString(a, powerlist)
                Wend
                'Daily powers
                a = 0
                powerlist = wksheet.Cells(init(6, n), k).Value2
                powername = GetSplitString(a, powerlist)
                While Len(powername) <> 0
                    a = a + 2
                    Call AddPowerByType(.ComboBox1, powername, P_BATTLE)
                    powername = GetSplitString(a, powerlist)
                Wend
                'Items powers (equipped)
                a = 0
                powerlist = wksheet.Cells(init(6, n), b).Value2
                powername = GetSplitString(a, powerlist)
                While Len(powername) <> 0
                    a = a + 1
                    powername = GetItemSpecificData(powername, "OnUse")
                    If Len(powername) <> 0 Then Call AddPowerByType(.ComboBox1, powername, P_BATTLE)
                    powername = GetSplitString(a, powerlist)
                Wend
                'Items powers (inventory)
                a = 0
                powerlist = wksheet.Cells(c + 4, 2).Value2
                powername = GetSplitString(a, powerlist)
                usedlist = .Label7.Caption
                While Len(powername) <> 0
                    a = a + 1
                    powername = GetItemSpecificData(powername, "OnUse")
                    'remove items already used by other characters during this round!
                    If Len(powername) <> 0 And InStr(1, usedlist, powername) > 0 Then
                        usedlist = RemoveFirstFromString(powername, usedlist)
                        powername = vbNullString
                    End If
                    If Len(powername) <> 0 Then Call AddPowerByType(.ComboBox1, powername, P_BATTLE)
                    powername = GetSplitString(a, powerlist)
                Wend
                .show
                actor = init(6, n)
                power = GetPowerData(.ComboBox1.value)
                'Do action
                If CLng(.Label6.Caption) = P_SINGLE Then
                    Target = GetLine(.ComboBox2.value, wksheet)
                    Call ApplyPower(actor, Target, power)
                ElseIf CLng(.Label6.Caption) = P_SELF Then
                    Call ApplyPower(actor, actor, power)
                ElseIf CLng(.Label6.Caption) = P_PARTY Then
                    For a = 1 To party(0)
                        Call ApplyPower(actor, party(a), power)
                    Next
                ElseIf CLng(.Label6.Caption) = P_ENEMY Then
                    For a = 1 To enemy(0)
                        If wksheet.Cells(enemy(a), i).Value2 > 0 Then Call ApplyPower(actor, enemy(a), power)
                    Next
                End If
            End With
        ElseIf init(5, n) = 0 And Not monsterSurprised Then  'Enemy group
            'Get a generic player target
            Target = GetTarget(party)
            'No more targets (sanity check in fact should never happen here)!
            If Target < 0 Then
                Call EndBattle(False)
                Exit Sub
            End If
            'Select power and target and check for specific AI script
            actor = init(6, n)
            script = wksheet.Cells(actor, GetCol("Script", wksheet)).Value2
            If Len(script) <> 0 Then
                If Application.Run(script, actor, Target, wksheet) Then GoTo NextActor
            End If
            pow = GetDefaultAI(actor)
            power = pow.data
            'Do action
            If pow.targettype = P_SINGLE Then
                Target = IIf(pow.targetvalue > 0, pow.targetvalue, GetTarget(party))
                'MsgBox (init(0, n) & " is using " & pow.name & " against " & wksheet.Cells(target, 1).Value2)
                Call SetBattleLabel(init(0, n) & " is using " & pow.name & " against " & wksheet.Cells(Target, 1).Value2, RGB(0, 0, 0), RGB(224, 224, 224), Label12)
                Call ApplyPower(actor, Target, power)
            ElseIf pow.targettype = P_FRIENDLY Then
                Target = IIf(pow.targetvalue > 0, pow.targetvalue, GetTarget(enemy))
                'MsgBox (init(0, n) & " is targeting " & wksheet.Cells(target, 1).Value2 & " with " & pow.name)
                Call SetBattleLabel(init(0, n) & " is targeting " & wksheet.Cells(Target, 1).Value2 & " with " & pow.name, RGB(0, 0, 0), RGB(224, 224, 224), Label12)
                Call ApplyPower(actor, Target, power)
            ElseIf pow.targettype = P_SELF Then
                'MsgBox (init(0, n) & " is using " & pow.name & " on himself!")
                Call SetBattleLabel(init(0, n) & " is using " & pow.name & " on himself!", RGB(0, 0, 0), RGB(224, 224, 224), Label12)
                Call ApplyPower(actor, actor, power)
            ElseIf pow.targettype = P_PARTY Then
                'MsgBox (init(0, n) & " is using " & pow.name & " on his whole group!")
                Call SetBattleLabel(init(0, n) & " is using " & pow.name & " on his whole group!", RGB(0, 0, 0), RGB(224, 224, 224), Label12)
                For a = 1 To enemy(0)
                    If wksheet.Cells(enemy(a), i).Value2 > 0 Then Call ApplyPower(actor, enemy(a), power)
                Next
            ElseIf pow.targettype = P_ENEMY Then
                'MsgBox (init(0, n) & " is using " & pow.name & " on the party!")
                Call SetBattleLabel(init(0, n) & " is using " & pow.name & " on the party!", RGB(0, 0, 0), RGB(224, 224, 224), Label12)
                For a = 1 To party(0)
                    If wksheet.Cells(party(a), i).Value2 > 0 Then Call ApplyPower(actor, party(a), power)
                Next
            End If
        End If
    'Save against status if paralyzed/asleep
    ElseIf wksheet.Cells(init(6, n), i).Value2 > 0 And (state And PARALYSIS) > 0 Then
        a = GetCol("Con", wksheet)
        If DoSavingThrow(wksheet.Cells(init(6, n), a).Value2, 80) Then
            MsgBox (init(0, n) & " is free from paralysis!")
            Call RemoveStatus(CLng(init(6, n)), PARALYSIS)
        Else
            MsgBox (init(0, n) & " is paralyzed!")
        End If
    ElseIf wksheet.Cells(init(6, n), i).Value2 > 0 And (state And ASLEEP) > 0 Then
        a = GetCol("Men", wksheet)
        If DoSavingThrow(wksheet.Cells(init(6, n), a).Value2, 70) Then
            MsgBox (init(0, n) & " wakes up!")
            Call RemoveStatus(CLng(init(6, n)), ASLEEP)
        Else
            MsgBox (init(0, n) & " is asleep!")
        End If
    'Remove status effects if character is dead!
    ElseIf wksheet.Cells(init(6, n), i).Value2 <= 0 Then
        wksheet.Cells(init(6, n), m).Value2 = 0
    End If
NextActor:
    Call UpdateStats
Next
'******************************************************************************
'End of round, check again if a side has lost after last character has acted!
'Mark both sides as no more surprised!
'Remove defense state if a character was using defense!
'Reset list of items used by characters!
'******************************************************************************
If GetNumAlive(party) = 0 Then
    Call EndBattle(False)
    Exit Sub
End If
If GetNumAlive(enemy) = 0 Then
    Call EndBattle(True)
    Exit Sub
End If
partySurprised = False
monsterSurprised = False
'Remove defending state and reset items list
For a = 1 To party(0)
    Call RemoveStatus(party(a), DEFENSE)
Next
ArenaAction.Label7.Caption = vbNullString
'******************************************************************************
'Enable buttons to show round has ended!
'******************************************************************************
Call SetButtons(True)
End Sub

Private Sub EndBattle(won As Boolean)
Dim a As Long, i As Long, j As Long, xp As Long, gp As Long, drop As Long, item As String, wksheet As Worksheet
Set wksheet = Worksheets("Battle sheet")
i = GetCol("Drop", wksheet)
j = GetCol("GameDrop", wksheet)
InBattle = False
If won Then
    MsgBox ("Party won!")
    For a = 1 To enemy(0)
        xp = xp + wksheet.Cells(enemy(a), 3).Value2
        gp = gp + GetValue(GetSplitString(0, wksheet.Cells(enemy(a), i).Value2))
        drop = GetValue(GetSplitString(0, wksheet.Cells(enemy(a), j).Value2))
        If RandomInt(1, 100) <= drop Then
            item = GetSplitString(1, wksheet.Cells(enemy(a), j).Value2)
            Call AddItemToInventory(item)
            MsgBox (item & " found!")
        End If
    Next
    xp = xp + CLng(Label1.Caption)
    If IsTrueMap Then
        Call ApplyXP(xp, gp, False, IIf(CurrentPartySize < 1, MAX_PARTY_SIZE, CurrentPartySize))
    Else
        Call ApplyXP(xp, gp, False, MAX_PARTY_SIZE)
    End If
    'Remove sealed/sleep status and check for level up
    For a = 1 To party(0)
        Call RemoveTemporaryStatus(party(a))
        Call CheckLevelUp(party(a))
    Next
    'Level up out of party characters
    i = Application.min(GetSize("Party", wksheet), MAX_ROSTER_SIZE) - party(0)
    If i > 0 Then
        For a = party(0) + 2 To party(0) + i + 1
            Call CheckLevelUp(a, True)
        Next
    End If
    'Start next level if boss battle and objective completed
    If CheckBox1.value Then
        MapObjective = MapObjective - 1
        If MapObjective < 1 Then Call StartNextLevel
    End If
Else
    MsgBox ("Party defeated!")
    Call ResetGameVariables
End If
Unload ArenaAction
Unload Me
End Sub

Private Sub SetButtons(state As Boolean)
If state = True Then
    CommandButton1.Enabled = True
    CommandButton2.Enabled = True
    CommandButton1.Visible = True
    CommandButton2.Visible = True
    If DebugMode Then
        CommandButton3.Enabled = True
        CommandButton3.Visible = True
        CommandButton4.Enabled = True
        CommandButton4.Visible = True
    End If
Else
    CommandButton1.Enabled = False
    CommandButton2.Enabled = False
    CommandButton1.Visible = False
    CommandButton2.Visible = False
    If DebugMode Then
        CommandButton3.Enabled = False
        CommandButton3.Visible = False
        CommandButton4.Enabled = False
        CommandButton4.Visible = False
    End If
End If
'Disable flee option if it's a boss
If CheckBox1.value Or CheckBox2.value Then CommandButton2.Enabled = False
End Sub

Private Function GetAgiDiff() As Long
Dim a As Long, i As Long, j As Long, num1 As Long, val1 As Long, num2 As Long, val2 As Long, wksheet As Worksheet
GetAgiDiff = 50
If party(0) = 0 Or enemy(0) = 0 Then Exit Function
Set wksheet = Worksheets("Battle sheet")
i = GetCol("HP", wksheet)
j = GetCol("Agi", wksheet)
For a = 1 To party(0)
    If wksheet.Cells(party(a), i).Value2 > 0 Then 'only if alive
        val1 = val1 + wksheet.Cells(party(a), j).Value2
        num1 = num1 + 1
        Exit For 'Comment out to use full party instead
    End If
Next
For a = 1 To enemy(0)
    If wksheet.Cells(enemy(a), i).Value2 > 0 Then 'only if alive
        val2 = val2 + wksheet.Cells(enemy(a), j).Value2
        num2 = num2 + 1
    End If
Next
If num1 = 0 Or num2 = 0 Then Exit Function
val1 = val1 / num1
val2 = val2 / num2
GetAgiDiff = (val1 - val2) + RandomInt(1, DICE_BASE)
End Function

Private Sub UserForm_Initialize()
Dim path As String
Call AdjustSize(Me, Fullscreen)
Call TranslateForm(Me)
MsgBox ("The party encountered an enemy!")
If Not IsTrueMap Then
    path = GetRandomBackground
    If Len(path) <> 0 Then Image11.picture = LoadPictureGDI(path)
End If
path = GetFilePath("E:\Download\RPG art\ConsoleRPG\Backgrounds\Statusbar.png", "backgrounds\")
If Len(path) <> 0 Then Image12.picture = LoadPictureGDI(path)
End Sub

Private Sub UserForm_Activate()
Dim a As Long, b As Long, i As Long, j As Long, rand As Long, wksheet As Worksheet
Call UpdateStats
pictureLoaded = True
InBattle = True
Label1.Caption = 0
'Reset temporary stats
Set wksheet = Worksheets("Battle sheet")
i = GetLine("Party", wksheet)
j = GetCol("M-For", wksheet)
For a = i + 1 To i + party(0)
    For b = 0 To FULL_STATS - 1
        wksheet.Cells(a, b + j).value = 0
    Next
    Call RemoveTemporaryStatus(a)
Next
i = GetLine("Enemy", wksheet)
For a = i + 1 To i + enemy(0)
    For b = 0 To FULL_STATS - 1
        wksheet.Cells(a, b + j).value = 0
    Next
    Call RemoveTemporaryStatus(a)
Next
'Check if party or monsters surprised (only if non-boss battle)
If Not CheckBox1.value Then
    rand = GetAgiDiff
    If rand > MONSTER_SURPRISED Then
        monsterSurprised = True
    ElseIf rand < PARTY_SURPRISED Then
        partySurprised = True
    End If
End If
If partySurprised Then
    Call SetBattleLabel("Party was surprised!", RGB(0, 0, 0), RGB(224, 224, 224), Label12)
    Call DoRound
ElseIf monsterSurprised Then
    Call SetBattleLabel("Surprise attack!", RGB(0, 0, 0), RGB(224, 224, 224), Label12)
End If
'Show available menu options
Call SetButtons(True)
End Sub

Private Sub CommandButton1_Click()
Call DoRound
End Sub

Private Sub CommandButton2_Click()
Dim a As Long, rand As Long
'Check if party can escape
rand = GetAgiDiff
If rand < FLEE_DIFFICULTY And Not monsterSurprised Then
    Call SetBattleLabel("Cannot escape!", RGB(0, 0, 0), RGB(224, 224, 224), Label12)
    partySurprised = True
    Call DoRound
    Exit Sub
End If
'Remove sealed/sleep status
For a = 1 To party(0)
    Call RemoveTemporaryStatus(party(a))
Next
Unload ArenaAction
Unload Me
If WorldInitialized Then PlayerPos.Select
End Sub

Private Sub CommandButton3_Click()
CombatManager.show
Call UpdateStats
End Sub

Private Sub CommandButton4_Click()
MainMenu.show
Call UpdateStats
End Sub

Private Sub UserForm_QueryClose(Cancel As Integer, CloseMode As Integer)
Dim choice As Integer
If CloseMode = 0 Then
    choice = MsgBox("En quittant de cette façon, la partie sera terminée, êtes vous sûr?", vbYesNo)
    If choice = vbNo Then
        Cancel = CloseMode = 0
    Else
        Call EndBattle(False)
    End If
End If
End Sub

