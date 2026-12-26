$ErrorActionPreference = 'Stop'
$p = 'D:\Project 1\StudyBuddy\StudyBuddy_Project_Report_Corrected.docx'
$w = New-Object -ComObject Word.Application
$w.Visible = $false
$doc = $w.Documents.Open($p)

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
  'All 13 unit and feature widget tests in validators_test.dart and study_focus_exam_test.dart passed.' = 'The core validator and study-focus test files pass; the smoke test also passes with the current ThemeProvider wrapper.'
  'The smoke test in test/widget_test.dart needs to wrap MyApp in ChangeNotifierProvider<ThemeProvider> to match main.dart.' = 'The smoke test wraps MyApp with ChangeNotifierProvider<ThemeProvider>, matching the theme-state setup in main.dart.'
  'Fix test/widget_test.dart provider wrapping and expand integration test coverage.' = 'Expand integration test coverage across authentication, Supabase synchronization, and academic workflows.'
  'Live LLM responses require an active internet connection and a user-supplied Groq API key; otherwise, the built-in AiFallbackEngine is used.' = 'Live LLM responses require internet access and an active Groq API key. The app reads a stored key from SharedPreferences or, when none is stored, the app-bundled default key; otherwise, the built-in AiFallbackEngine is used.'
  'Groq API keys are stored locally in SharedPreferences rather than hardcoded.' = 'Groq API keys entered by the user are stored locally in SharedPreferences. The distributed source must not retain any production secret.'
  'Four wellness modules (Mood Tracker, Stress Quiz, Meditation, Counselor Appointments)' = 'Companion counselor and AI wellness features'
  'No (Stress, Free Resource & Expert Appointment)' = 'No (Static Free Resources & Counselor Directory)'
}

foreach ($key in $replacements.Keys) {
  $find = $doc.Content.Find
  $find.ClearFormatting()
  $find.Replacement.ClearFormatting()
  $find.Text = $key
  $find.Replacement.Text = $replacements[$key]
  $find.Execute([ref]'', [ref]$false, [ref]$false, [ref]$false, [ref]$false, [ref]$false, [ref]$true, [ref]1, [ref]$false, [ref]$replacements[$key], [ref]2) | Out-Null
}

$doc.Save()
$pdf = 'D:\Project 1\StudyBuddy\StudyBuddy_Project_Report_Corrected.pdf'
$doc.ExportAsFixedFormat($pdf, 17, $false, 0)
$doc.Close()
$w.Quit()
[Runtime.Interopservices.Marshal]::ReleaseComObject($doc) | Out-Null
[Runtime.Interopservices.Marshal]::ReleaseComObject($w) | Out-Null
Write-Output 'Report updated and PDF exported.'
