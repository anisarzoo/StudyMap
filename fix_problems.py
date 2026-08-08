import os
import re

repo_dir = 'c:/Users/anisa/Desktop/StudyMap/lib/data/repositories'
for filename in os.listdir(repo_dir):
    if not filename.endswith('.dart'): continue
    filepath = os.path.join(repo_dir, filename)
    with open(filepath, 'r') as f:
        content = f.read()

    lines = content.split('\n')
    new_lines = []
    model_name = None
    for line in lines:
        if "import '../models/" in line and "as domain" not in line:
            new_lines.append(line.replace(";", " as domain;"))
            model_file = line.split("import '../models/")[1].split(".dart';")[0]
            model_name = ''.join(word.title() for word in model_file.split('_'))
        else:
            new_lines.append(line)
            
    content = '\n'.join(new_lines)
    
    if model_name:
        content = re.sub(r'\b' + model_name + r'\b(?!Repository)(?!Companion)(?!sCompanion)', 'domain.' + model_name, content)
        
        # fix daily_summary drift.Value error
        if "daily_summary" in filename:
            content = content.replace("drift.Value(existing.totalStudySeconds + seconds)", "drift.Value<int>(existing.totalStudySeconds + seconds)")
            content = content.replace("drift.Value(existing.sessionsCompleted + 1)", "drift.Value<int>(existing.sessionsCompleted + 1)")
        
        with open(filepath, 'w') as f:
            f.write(content)

theme_path = 'c:/Users/anisa/Desktop/StudyMap/lib/app/theme/app_theme.dart'
with open(theme_path, 'r') as f:
    theme_content = f.read()

theme_content = theme_content.replace('cardTheme: const CardTheme(', 'cardTheme: const CardThemeData(')
theme_content = theme_content.replace('withOpacity', 'withValues(alpha: ')
theme_content = re.sub(r'withValues\(alpha:\s*(0\.\d+)\)', r'withValues(alpha: \1)', theme_content)

with open(theme_path, 'w') as f:
    f.write(theme_content)

print("Fixes applied.")
