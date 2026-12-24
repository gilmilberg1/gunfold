import sys; import os; H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H)
from post import post; post(sys.argv[1],'/tmp/bg_graded.png')
from PIL import Image
Image.open('/tmp/bg_graded.png').convert('RGB').save(H+'/../game/worlds/neon/street.webp',quality=94)
