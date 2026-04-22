import json
import copy
import glob

def split_panel(panel, type_id):
    if type_id == 'HPA':
        # Split into 3
        p1 = copy.deepcopy(panel)
        p2 = copy.deepcopy(panel)
        p3 = copy.deepcopy(panel)
        
        # We need unique IDs, just multiply by 10 or something
        p1['id'] = panel['id'] * 10
        p2['id'] = panel['id'] * 10 + 1
        p3['id'] = panel['id'] * 10 + 2
        
        p1['title'] = "🖥️ CPU Utilisation (HPA threshold: 80% - stays very low)"
        p2['title'] = "🔥 Queue Backlog (the real pressure - invisible to HPA)"
        p3['title'] = "📦 Replicas (stays at 1 - HPA never triggers)"
        
        p1['gridPos'] = {'x': 0, 'y': panel['gridPos']['y'], 'w': 8, 'h': panel['gridPos']['h']}
        p2['gridPos'] = {'x': 8, 'y': panel['gridPos']['y'], 'w': 8, 'h': panel['gridPos']['h']}
        p3['gridPos'] = {'x': 16, 'y': panel['gridPos']['y'], 'w': 8, 'h': panel['gridPos']['h']}
        
        # Targets
        p1['targets'] = [panel['targets'][0]]
        p2['targets'] = [panel['targets'][1]]
        p3['targets'] = [panel['targets'][2]]
        
        # We can try to keep overrides if they apply by name, since we kept the names it should be fine.
        return [p1, p2, p3]
    elif type_id == 'KEDA':
        p1 = copy.deepcopy(panel)
        p2 = copy.deepcopy(panel)
        
        p1['id'] = panel['id'] * 10
        p2['id'] = panel['id'] * 10 + 1
        
        p1['title'] = "🔥 Queue Backlog (crosses 3 → KEDA fires)"
        p2['title'] = "⚡ Replicas (KEDA scales 1 → 6)"
        
        p1['gridPos'] = {'x': 0, 'y': panel['gridPos']['y'], 'w': 8, 'h': panel['gridPos']['h']}
        p2['gridPos'] = {'x': 8, 'y': panel['gridPos']['y'], 'w': 8, 'h': panel['gridPos']['h']}
        
        p1['targets'] = [panel['targets'][0]]
        p2['targets'] = [panel['targets'][1]]
        
        return [p1, p2]

for f in glob.glob('./grafana/*.json'):
    with open(f, 'r') as file:
        try:
            data = json.load(file)
        except:
            continue
            
    if 'panels' not in data:
        continue
        
    new_panels = []
    for panel in data['panels']:
        if 'title' in panel and "HPA Cannot See The Problem" in panel['title']:
            new_panels.extend(split_panel(panel, 'HPA'))
        elif 'title' in panel and "KEDA: Queue Backlog \u2192 Scale-Out" in panel['title']:
            new_panels.extend(split_panel(panel, 'KEDA'))
        else:
            new_panels.append(panel)
            
    data['panels'] = new_panels
    
    with open(f, 'w') as file:
        json.dump(data, file, indent=2)

print("Done adjusting json panels.")
