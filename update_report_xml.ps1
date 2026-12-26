$ErrorActionPreference = 'Stop'
$root = 'D:\Project 1\StudyBuddy'
$src = Join-Path $root 'StudyBuddy_Project_Report.docx'
$dst = Join-Path $root 'StudyBuddy_Project_Report_Corrected.docx'
$edit = Join-Path $root '.report_xml_edit'
if (Test-Path $edit) { Remove-Item $edit -Recurse -Force }
New-Item -ItemType Directory -Force $edit | Out-Null
tar -xf $src -C $edit

$docPath = Join-Path $edit 'word\document.xml'
$text = [IO.File]::ReadAllText($docPath)
$replacements = [ordered]@{
  'llama-3.3-70b-versatile fallback' = 'openai/gpt-oss-120b fallback'
  'llama-3.3-70b-versatile' = 'openai/gpt-oss-120b'
  'llama-3.3-70b' = 'openai/gpt-oss-120b'
  'qwen/qwen3.8-27b with llama-3.3-70b-versatile fallback' = 'qwen/qwen3.8-27b with openai/gpt-oss-120b fallback'
  'qwen3.8-27b / llama-3.3-70b' = 'qwen3.8-27b / openai/gpt-oss-120b'
  'Companion wellness modules—including' = 'Companion support—including'
  'Mood Tracker with 7-day trend charts, a Stress Self-Assessment Quiz, a Guided Breathing & Meditation Audio Coach, and Counselor Appointment Booking' = 'AI wellness guidance and Counselor Appointment Booking'
  'four companion wellness modules' = 'companion counseling and AI wellness guidance features'
  'Four wellness screens (Mood Tracker, Stress Quiz, Meditation, and Counselor Appointments) exist in lib/screens/ but are not currently linked from the HomeScreen grid or drawer.' = 'The implemented Counselor Appointment module is available in lib/screens/appointment_screen.dart but is not linked from the current HomeScreen grid or drawer. Dedicated Mood, Stress Quiz, and Meditation screen files are not present in the current codebase.'
  'Supabase PostgreSQL tables (profiles and moods)' = 'a Supabase PostgreSQL profiles table'
  'auth.users, profiles, moods' = 'auth.users and profiles'
  'profiles and moods Tables' = 'profiles Table'
  'profiles and moods' = 'profiles'
  '18 screens' = '15 screens'
  '1 Failed (missing ThemeProvider wrapper in test harness; works in main.dart)' = 'Passed (ThemeProvider wrapper configured)'
  'All 13 unit and feature widget tests in validators_test.dart and study_focus_exam_test.dart passed.' = 'The core validator and study-focus test files pass; the smoke test passes with the current ThemeProvider wrapper.'
  'The smoke test in test/widget_test.dart needs to wrap MyApp in ChangeNotifierProvider<ThemeProvider> to match main.dart.' = 'The smoke test wraps MyApp with ChangeNotifierProvider<ThemeProvider>, matching the theme-state setup in main.dart.'
  'Fix test/widget_test.dart provider wrapping and expand integration test coverage.' = 'Expand integration test coverage across authentication, Supabase synchronization, and academic workflows.'
  'Live LLM responses require an active internet connection and a user-supplied Groq API key; otherwise, the built-in AiFallbackEngine is used.' = 'Live LLM responses require internet access and an active Groq API key. The app reads a stored key from SharedPreferences or, when none is stored, the app-bundled default key; otherwise, the built-in AiFallbackEngine is used.'
  'Groq API keys are stored locally in SharedPreferences rather than hardcoded.' = 'Groq API keys entered by the user are stored locally in SharedPreferences. The distributed source must not retain any production secret.'
  'Four wellness modules (Mood Tracker, Stress Quiz, Meditation, Counselor Appointments)' = 'Companion counselor and AI wellness features'
  'No (Stress, Free Resource & Expert Appointment)' = 'No (Static Free Resources & Counselor Directory)'
}
foreach ($key in $replacements.Keys) { $text = $text.Replace($key, $replacements[$key]) }
[IO.File]::WriteAllText($docPath, $text, [Text.UTF8Encoding]::new($false))

Add-Type -AssemblyName System.Drawing
$media = Join-Path $edit 'word\media'
function New-Canvas($w,$h,$title) {
  $bmp = New-Object Drawing.Bitmap($w,$h)
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAlias
  $g.Clear([Drawing.Color]::White)
  $titleFont = New-Object Drawing.Font('Segoe UI',22,[Drawing.FontStyle]::Bold)
  $g.DrawString($title,$titleFont,[Drawing.Brushes]::DarkCyan,[Drawing.RectangleF]::new(50,25,1100,45))
  $subFont = New-Object Drawing.Font('Segoe UI',11)
  $g.DrawString('StudyBuddy - implementation-aligned diagram',$subFont,[Drawing.Brushes]::Gray,[Drawing.RectangleF]::new(50,68,1100,30))
  return @($bmp,$g)
}
function Draw-Box($g,$x,$y,$w,$h,$text,$fill,$border) {
  $brush = New-Object Drawing.SolidBrush([Drawing.Color]::$fill)
  $pen = New-Object Drawing.Pen([Drawing.Color]::$border,2)
  $g.FillRectangle($brush,$x,$y,$w,$h)
  $g.DrawRectangle($pen,$x,$y,$w,$h)
  $font = New-Object Drawing.Font('Segoe UI',13,[Drawing.FontStyle]::Bold)
  $r = [Drawing.RectangleF]::new($x+8,$y+8,$w-16,$h-16)
  $sf = New-Object Drawing.StringFormat
  $sf.Alignment='Center'; $sf.LineAlignment='Center'
  $g.DrawString($text,$font,[Drawing.Brushes]::Black,$r,$sf)
}
function Save-Bmp($bmp,$path) { $bmp.Save($path,[Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose() }

# Unified Activity Diagram
$a = New-Canvas 1200 720 'Figure 3.1: Unified Activity Diagram'
$b=$a[0]; $g=$a[1]
Draw-Box $g 450 120 300 62 'Login / Register / OTP' 'WhiteSmoke' 'Teal'
Draw-Box $g 450 205 300 62 '4-Step Academic Onboarding' 'WhiteSmoke' 'Teal'
Draw-Box $g 450 290 300 62 'Student Helper Hub' 'Teal' 'Teal'
Draw-Box $g 55 390 250 70 'Courses & CGPA Simulator' 'WhiteSmoke' 'DodgerBlue'
Draw-Box $g 325 390 250 70 'Study Planner / Pomodoro' 'WhiteSmoke' 'Orange'
Draw-Box $g 595 390 250 70 'AI Tutor / Adaptive Quiz' 'WhiteSmoke' 'MediumPurple'
Draw-Box $g 865 390 250 70 'Resources / Appointment' 'WhiteSmoke' 'SeaGreen'
Draw-Box $g 450 535 300 62 'Persist Locally / Sync Profile' 'WhiteSmoke' 'Teal'
$pen=[Drawing.Pen]::new([Drawing.Color]::Teal,3); $pen.EndCap='ArrowAnchor'
foreach($y in 182,267){$g.DrawLine($pen,600,$y,600,$y+23)}
$g.DrawLine($pen,600,352,600,390); $g.DrawLine($pen,600,460,600,535)
foreach($x in 180,450,720,990){$g.DrawLine($pen,600,352,$x,390)}
Save-Bmp $b (Join-Path $media 'image2.png')

# Use Case Diagram
$a=New-Canvas 1200 720 'Figure 3.2: Use Case Diagram'
$b=$a[0]; $g=$a[1]
Draw-Box $g 350 110 500 540 'STUDENT SYSTEM BOUNDARY' 'WhiteSmoke' 'Teal'
Draw-Box $g 50 340 180 80 'Student' 'WhiteSmoke' 'Black'
$uses=@('Register / Login / OTP','Onboarding & Profile','Manage Courses','CGPA What-If','Study Planner & Pomodoro','Exam Alerts & AI Notes','AI Tutor & Quiz','Resources & Appointments','Light / Dark Theme')
$ys=150,205,260,315,370,425,480,535,590
for ($i = 0; $i -lt $uses.Count; $i++) {Draw-Box $g 430 $ys[$i] 340 42 $uses[$i] 'White' 'Teal'}
Draw-Box $g 980 220 180 70 'Supabase' 'WhiteSmoke' 'DodgerBlue'
Draw-Box $g 980 360 180 70 'Groq AI' 'WhiteSmoke' 'MediumPurple'
Draw-Box $g 980 500 180 70 'Local Storage' 'WhiteSmoke' 'SeaGreen'
$pen=[Drawing.Pen]::new([Drawing.Color]::Teal,2)
for ($i = 0; $i -lt $uses.Count; $i++) { $g.DrawLine($pen,230,380,430,$ys[$i]+21) }
Save-Bmp $b (Join-Path $media 'image6.png')

# ER and Local Storage Diagram
$a=New-Canvas 1200 720 'Figure 3.4: ER & Local Storage Diagram'
$b=$a[0]; $g=$a[1]
Draw-Box $g 55 150 260 170 'auth.users
id, email, metadata' 'WhiteSmoke' 'DodgerBlue'
Draw-Box $g 470 150 260 170 'profiles
id, name, department, semester,
CGPA, credits, strong/weak basics' 'WhiteSmoke' 'DodgerBlue'
Draw-Box $g 885 150 260 170 'Supabase Cloud
Authentication + Profiles' 'WhiteSmoke' 'Teal'
Draw-Box $g 55 430 260 150 'courses & retakes
JSON / SharedPreferences' 'WhiteSmoke' 'Teal'
Draw-Box $g 355 430 260 150 'study tasks / exams / notes
JSON / SharedPreferences' 'WhiteSmoke' 'Teal'
Draw-Box $g 655 430 260 150 'tutor sessions / appointments
JSON / SharedPreferences' 'WhiteSmoke' 'Teal'
Draw-Box $g 955 430 190 150 'app preferences
Theme / Groq key' 'WhiteSmoke' 'MediumPurple'
$pen=[Drawing.Pen]::new([Drawing.Color]::Teal,3); $pen.EndCap='ArrowAnchor'
$g.DrawLine($pen,315,235,470,235); $g.DrawLine($pen,730,235,885,235)
foreach($x in 185,485,785){$g.DrawLine($pen,600,320,$x,430)}
Save-Bmp $b (Join-Path $media 'image8.png')

# DFD Level 1
$a=New-Canvas 1200 720 'Figure 3.6: DFD Level 1 - Major Processes & Data Stores'
$b=$a[0]; $g=$a[1]
Draw-Box $g 45 330 170 90 'Student
External Entity' 'WhiteSmoke' 'Black'
Draw-Box $g 300 120 300 70 '1.0 Authentication
& Onboarding' 'WhiteSmoke' 'Teal'
Draw-Box $g 300 250 300 70 '2.0 Courses & CGPA
Analytics' 'WhiteSmoke' 'DodgerBlue'
Draw-Box $g 300 380 300 70 '3.0 Study Planner
Pomodoro & Exams' 'WhiteSmoke' 'Orange'
Draw-Box $g 300 510 300 70 '4.0 AI Tutor
Quiz & Notes' 'WhiteSmoke' 'MediumPurple'
Draw-Box $g 300 640 300 70 '5.0 Resources
& Appointments' 'WhiteSmoke' 'SeaGreen'
Draw-Box $g 760 120 300 70 'D1: Supabase Profiles' 'WhiteSmoke' 'Teal'
Draw-Box $g 760 250 300 70 'D2: Courses / Retakes' 'WhiteSmoke' 'DodgerBlue'
Draw-Box $g 760 380 300 70 'D3: Tasks / Exams / Notes' 'WhiteSmoke' 'Orange'
Draw-Box $g 760 510 300 70 'D4: Groq Key / Theme' 'WhiteSmoke' 'MediumPurple'
Draw-Box $g 760 640 300 70 'D5: Tutor / Appointments' 'WhiteSmoke' 'SeaGreen'
$pen=[Drawing.Pen]::new([Drawing.Color]::Teal,2); $pen.EndCap='ArrowAnchor'
for($y=155;$y<=675;$y+=130){$g.DrawLine($pen,215,375,300,$y)}
for($y=155;$y<=675;$y+=130){$g.DrawLine($pen,600,$y,760,$y)}
Save-Bmp $b (Join-Path $media 'image10.png')

if (Test-Path $dst) { Remove-Item $dst -Force }
Set-Location $edit
# Use zip-compatible archive packaging
& tar -a -cf $dst *
Write-Output 'Corrected DOCX package created.'
