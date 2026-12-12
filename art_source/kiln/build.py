"""blender -b --factory-startup -P art_source/kiln/build.py -- [raider emberrunner brute sapper keepers hold grove cob]"""
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
roles=['raider','emberrunner','brute','sapper','keepers','hold','grove','cob']
for role in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else roles):
    if role=='grove':
        import grove
        for kind in ['pine_tree','birch_tree','elder_oak']:grove.build(kind)
    elif role=='cob':
        import steed
        steed.build()
    elif role=='hold':
        import hold
        hold.build()
    elif role=='keepers' or role.startswith('dwarf_'):
        import keepers
        keepers.build(role)
    else:
        import thieves
        thieves.build(role)
