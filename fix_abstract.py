import os
import re

models_dir = 'c:/Users/anisa/Desktop/StudyMap/lib/data/models'
for filename in os.listdir(models_dir):
    if not filename.endswith('.dart') or filename.endswith('.freezed.dart') or filename.endswith('.g.dart'):
        continue
    
    filepath = os.path.join(models_dir, filename)
    with open(filepath, 'r') as f:
        content = f.read()

    lines = content.split('\n')
    new_lines = []
    for line in lines:
        if line.startswith('class ') and ' with _$' in line:
            new_lines.append('abstract ' + line)
        else:
            new_lines.append(line)
            
    with open(filepath, 'w') as f:
        f.write('\n'.join(new_lines))

print("Added abstract to classes.")
