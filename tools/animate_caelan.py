"""Bake Caelan's articulated pixel poses and their sword sockets into Godot's atlas."""
import math
import re
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "juego/realtime"
ASSETS = ROOT / "assets"
INK, BOOT, LEATHER = "#231b1c", "#473126", "#805538"
CLOTH, LINEN, LIGHT = "#a17d55", "#d4b487", "#f2d5a3"
PINE, TEAL, HEM = "#203c37", "#365c50", "#648171"
SKIN, GOLD = "#e6ae72", "#d5a451"

# Horizontal reach, hand height, torso lean, knee compression. Each key is an
# authored contact, anticipation, strike or recovery on the gameplay timeline.
KEYS = {
    "light_first": [(2,11,0,0),(-7,2,-2,2),(15,1,4,3),(13,5,3,2),(7,8,1,1),(2,11,0,0)],
    "light_second": [(5,10,1,1),(0,13,-1,2),(-6,7,-3,4),(14,-4,4,3),(11,-7,3,1),(6,3,1,0),(2,11,0,0)],
    "heavy": [(2,11,0,0),(-3,1,-1,2),(-5,-10,-3,3),(-4,-13,-4,4),(15,0,5,4),(13,9,5,5),(9,10,3,3),(2,11,0,0)],
    "guard": [(2,11,0,0),(5,6,-1,1),(7,1,-2,2),(8,-2,-2,3)],
    "guard_break": [(8,-2,-2,3),(1,-9,-4,2),(-6,-6,-5,3),(-5,5,-4,5),(0,12,-2,3),(2,11,0,0)],
    "drink": [(2,11,0,0),(4,7,0,1),(5,1,1,1),(4,-5,1,0),(3,-6,0,0),(5,2,0,1),(2,11,0,0)],
    "pulse": [(2,10,0,0),(-3,5,-3,3),(15,-2,4,2),(13,1,3,2),(3,9,0,0)],
    "hurt": [(1,8,-1,1),(-5,3,-4,4),(-2,7,-2,3),(2,11,0,0)],
    "fall": [(2,11,0,0),(-2,6,-2,2),(-5,2,-3,4),(-7,3,-3,6),(-5,8,-2,7),(-2,10,-1,7),(0,11,0,7)],
}

def point(x, y):
    return round(x), round(y)

def joint(a, b, length, bend):
    dx, dy = b[0]-a[0], b[1]-a[1]
    distance = max(0.1, math.hypot(dx, dy))
    offset = math.sqrt(max(0, length**2 - (distance/2)**2)) * bend
    return point((a[0]+b[0])/2 - dy/distance*offset, (a[1]+b[1])/2 + dx/distance*offset)

def render(action, facing, frame, count, head):
    side = facing in ("left","right")
    back = facing == "back"
    phase = 2*math.pi*frame/count
    stride = math.sin(phase)
    swing = compression = lean = sway = lift = 0
    reach, height = 2, 11
    if action in KEYS:
        reach, height, lean, compression = KEYS[action][frame]
        swing = lean * .65
    elif action == "idle":
        lift = [0,-1,-2,-1][frame]
        reach += [0,0,1,1][frame]
    elif action in ("start","stop","turn"):
        weight = {"start":[0,.45,1],"stop":[1,.45,0],"turn":[-.8,0,.8]}[action][frame]
        swing, lean, compression = 5*weight, 3*weight, 1+abs(weight)
        reach, height = 3-4*weight, 10-3*abs(weight)
    else:
        amp = {"run":8,"backstep":-4,"sidestep":4,"guard_step":3}[action]
        swing, lift = amp*stride, -2*abs(math.cos(phase))
        lean = 2 + 1.8*math.cos(phase) if action == "run" else -1
        sway = 2*stride if action == "sidestep" else 0
        reach, height = (8,-1) if action == "guard_step" else (3-swing*.8, 9-abs(stride)*3)
    axis = 1 if side or back else -1
    hipx = 32 + sway + lean*.35
    hipy = 44 + compression*.45 + lift
    chest = hipx + axis*lean*.65
    shoulder_y = 32 + compression + lift
    im = Image.new("RGBA",(64,64))
    d = ImageDraw.Draw(im)
    def poly(vertices, color, outline=None):
        d.polygon([point(x,y) for x,y in vertices],fill=color,outline=outline)
    def segment(a,b,w,color):
        d.line([a,b],fill=INK,width=w+2)
        d.line([a,b],fill=color,width=w)
    def leg(sign):
        stride_x = swing*sign if side or action=="sidestep" else swing*sign*.17
        raised = max(0, swing*sign)
        if action == "run":
            raised = 7*max(0, -sign*math.cos(phase))
        foot = point(hipx + sign*(3 if side else 5)+stride_x, 57 - raised*(.45 if side else .8))
        hip = point(hipx+sign*3,hipy)
        knee = joint(hip,foot,8, -1 if side else -sign)
        segment(hip,knee,5, "#594034" if sign<0 else "#72513b")
        segment(knee,foot,4,BOOT)
        x,y=foot
        poly([(x-3,y-3),(x+2,y-3),(x+4,y),(x+4,y+1),(x-3,y+1)],LEATHER,INK)
        d.line((x-2,y-3,x+1,y-3),fill="#b08a58")
    leg(-1)
    leg(1)
    def cape():
        x,y=chest,shoulder_y
        tail=hipx-(4 if side else 0)-swing*.4
        w=5 if side else 9
        poly([(x-w,y-3),(x+w-2,y-2),(tail+w,hipy+6),(tail+1,hipy+9),(tail-w-2,hipy+6)],PINE,INK)
        poly([(x-w+1,y),(x+1,y+1),(tail+2,hipy+5),(tail-w,hipy+4)],TEAL)
        d.line([point(tail-w+1,hipy+5),point(tail,hipy+7)],fill=HEM)
        if back:
            x,y=point(tail,hipy+1)
            poly([(x,y-3),(x+3,y),(x,y+3),(x-3,y)],GOLD)
            d.point((x,y),fill=PINE)
    def arm(main):
        sign = axis if main else -axis
        a=point(chest+sign*(3 if side else 6),shoulder_y)
        if main:
            dx = reach if side else axis*(reach*.75)
            if action=="drink" and height<3 and not side: dx = -sign*4
            dy = height
        elif action in ("heavy","guard","guard_step"):
            dx = (reach*.6+1) if side else axis*(7+reach*.32)
            dy = height*.62+3
        else:
            dx = (-reach*.55 if side else sign*(2+swing*.22))
            dy = 9 + min(3, abs(swing)*.25)
        scale=min(1,15/max(.01,math.hypot(dx,dy)))
        hand=point(a[0]+dx*scale,a[1]+dy*scale)
        elbow=joint(a,hand,7.8,1 if side else -sign)
        segment(a,elbow,5,LINEN if main else CLOTH)
        segment(elbow,hand,3,LEATHER)
        x,y=hand
        d.rounded_rectangle((x-2,y-2,x+2,y+2),1,fill=SKIN,outline=INK)
        d.point((x-1,y-1),fill=LIGHT)
        if main and action=="drink" and frame not in (0,count-1):
            d.rectangle((x+1,y-4,x+3,y-2),fill=GOLD)
            d.ellipse((x,y-2,x+4,y+3),fill="#ac4e43",outline=INK)
        return hand
    cape()
    if side or back:
        arm(False)
    w=5 if side else 7
    poly([(chest-w,shoulder_y-2),(chest+w,shoulder_y-2),(hipx+w-1,hipy-4),(hipx+w+1,hipy+1),(hipx-1,hipy+3),(hipx-w,hipy+1)],LINEN,INK)
    poly([(chest-w+1,shoulder_y),(chest-w+4,shoulder_y+1),(hipx-2,hipy),(hipx-w+1,hipy)],CLOTH)
    d.line([point(chest+2,shoulder_y+2),point(hipx+3,hipy-4)],fill=LIGHT,width=2)
    d.line([point(chest+w-2,shoulder_y),point(hipx-w+2,hipy-3)],fill=LEATHER,width=2)
    d.line([point(hipx-w,hipy-2),point(hipx+w-1,hipy-2)],fill=BOOT,width=3)
    d.point(point(hipx+1,hipy-2),fill=GOLD)
    if back: cape()
    poly([(chest-w-1,shoulder_y-3),(chest+w,shoulder_y-3),(chest+w-1,shoulder_y),(chest-1,shoulder_y+3),(chest-w,shoulder_y)],TEAL,INK)
    if not side and not back: arm(False)
    hx,hy=point(chest-18+(1 if side else 0),shoulder_y-26)
    if back:
        grip=arm(True)
    im.alpha_composite(head,(hx,hy))
    if not back:
        grip=arm(True)
    if action=="fall":
        angle=[0,6,16,33,55,78,86][frame]
        # Rotate the entire silhouette together and keep its contact with the ground.
        rotated=im.rotate(angle,resample=Image.Resampling.NEAREST,expand=True)
        silhouette=rotated.crop(rotated.getbbox())
        im=Image.new("RGBA",(64,64))
        im.alpha_composite(silhouette,((64-silhouette.width)//2,59-silhouette.height))
    if facing=="left":
        im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        grip=(63-grip[0],grip[1])
    return im,grip

REST_FOLDS = {
    "front": [[], [(28, 34)], [(0, 34)], [(0, 26)]],
    "back": [[], [(26, 32)], [(0, 32)], [(0, 26)]],
    "left": [[], [(28, 34)], [(0, 34)], [(0, 27)]],
    "right": [[], [(28, 34)], [(0, 34)], [(0, 27)]],
}
REST_REFERENCES = {"front": "front", "back": "back", "right": "side_right"}

def rest_pose(frame, original, facing):
    # Each pair removes one row from a fabric fold and restores it lower down.
    # Eyes, hands and feet keep their pixel proportions throughout the breath.
    body = original.copy()
    for top, bottom in REST_FOLDS[facing][frame]:
        body.paste(original.crop((0, top + 1, 36, bottom + 1)), (0, top))
    pose = Image.new("RGBA", (64, 64))
    pose.paste(body, (14, 7))
    return pose

def run_right_pose(frame, original):
    # Knee and ankle positions in the source sprite's pixel grid.
    steps = [
        ((15, 46), (12, 49), (23, 46), (25, 50)),
        ((15, 45), (14, 47), (22, 46), (23, 50)),
        ((19, 45), (16, 46), (20, 46), (19, 50)),
        ((23, 45), (20, 47), (17, 46), (15, 50)),
        ((23, 46), (25, 50), (15, 46), (12, 49)),
        ((22, 46), (23, 50), (15, 45), (14, 47)),
        ((20, 46), (19, 50), (19, 45), (16, 46)),
        ((17, 46), (15, 50), (23, 45), (20, 47)),
    ]
    far_knee, far_ankle, near_knee, near_ankle = steps[frame]
    rise = (0, 1, 2, 1)[frame % 4]
    lean = (0, 0, 1, 1)[frame % 4]
    canvas = Image.new("RGBA", (64, 64))
    draw = ImageDraw.Draw(canvas)
    outline = "#1a1a18"

    def leg(knee, ankle, near):
        hip_x = 14 + (19 if near else 17) + lean
        hip_y = 7 + 39 - rise
        knee_x, knee_y = 14 + knee[0], 7 + knee[1]
        ankle_x, ankle_y = 14 + ankle[0], 7 + ankle[1]
        fabric, light = ("#60412e", "#805337") if near else ("#423129", "#573d30")
        boot, boot_light = ("#3c2b24", "#6c4a35") if near else ("#2c2320", "#4b352b")
        # A full thigh and a stepped knee give the cloth volume below the hem.
        draw.polygon([
            (hip_x - 4, hip_y), (hip_x + 4, hip_y),
            (knee_x + 3, knee_y - 2), (knee_x + 3, knee_y + 1),
            (ankle_x + 2, ankle_y), (ankle_x - 3, ankle_y),
            (knee_x - 4, knee_y + 1), (knee_x - 4, knee_y - 1),
        ], fill=fabric, outline=outline)
        draw.polygon([
            (hip_x + 1, hip_y + 1), (hip_x + 3, hip_y + 2),
            (knee_x + 2, knee_y - 1), (knee_x + 1, knee_y + 1),
            (knee_x - 1, knee_y + 1), (knee_x - 1, knee_y - 1),
        ], fill=light)
        draw.polygon([
            (ankle_x - 3, ankle_y - 2), (ankle_x + 2, ankle_y - 2),
            (ankle_x + 2, ankle_y), (ankle_x + 5, ankle_y + 1),
            (ankle_x + 5, ankle_y + 2), (ankle_x - 3, ankle_y + 2),
        ], fill=boot, outline=outline)
        draw.line([(ankle_x - 2, ankle_y - 1), (ankle_x + 1, ankle_y - 1)], fill=boot_light)
        draw.line([(ankle_x + 1, ankle_y + 1), (ankle_x + 4, ankle_y + 1)], fill=boot_light)

    leg(far_knee, far_ankle, False)
    leg(near_knee, near_ankle, True)
    # Preserve the original hand, tunic hem and cape in front of the hips.
    torso = original.crop((0, 0, 36, 48))
    torso.paste((0, 0, 0, 0), (11, 43, 36, 48))
    canvas.alpha_composite(torso, (14 + lean, 7 - rise))
    return canvas

def main():
    resource=(ROOT/"caelan_frames.tres").read_text()
    regions=dict(re.findall(r'id="(frame_\d+_\d+)"\]\s*atlas = [^\n]+\nregion = Rect2\((\d+, \d+), 64, 64\)',resource))
    atlas=Image.new("RGBA",(1024,2176))
    grips=[]
    rest_references = {
        facing: Image.open(ASSETS/f"caelan_{reference}.png").convert("RGBA")
        for facing, reference in REST_REFERENCES.items()
    }
    # The original left profile ends at a straight crop through the back.
    rest_references["left"] = rest_references["right"].transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    animations = re.findall(r'"frames":\s*\[(.*?)\]\s*,\s*"loop":.*?"name": &"([^"]+)"', resource, re.DOTALL)
    for frames_data, name in animations:
        action,facing=name.rsplit("_",1)
        reference="side_right" if facing in ("left","right") else facing
        head=Image.open(ASSETS/f"caelan_{reference}.png").convert("RGBA").crop((0,0,36,25))
        ids=re.findall(r'SubResource\("(frame_\d+_\d+)"\)',frames_data)
        anchors=[]
        width = 40 if action=="run" else 36
        strip = Image.new("RGBA",(width*len(ids),54)) if action in ("run","idle") else None
        for i,region in enumerate(ids):
            frame,grip=render(action,facing,i,len(ids),head)
            if action == "idle" and facing in rest_references:
                frame = rest_pose(i, rest_references[facing], facing)
            elif name in ("run_right", "run_left"):
                frame = run_right_pose(i, rest_references["right"])
                if facing == "left":
                    frame = frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            atlas.paste(frame,tuple(map(int,regions[region].split(", "))))
            anchors.append(f"Vector2{grip}")
            if strip is not None:
                if action=="run":
                    bounds=frame.getbbox()
                    body=frame.crop(bounds).resize((bounds[2]-bounds[0],49),Image.Resampling.NEAREST)
                    left = max(0, min(width - body.width, bounds[0] - 12))
                    strip.paste(body,(i*width+left,3))
                else:
                    strip.paste(frame.crop((14,7,50,61)),(i*width,0))
        if strip is not None:
            strip.save(ASSETS/"caelan_animations"/f"{facing}_{action}.png")
        if action in ("light_first","light_second","heavy","start","stop","turn","backstep","sidestep"):
            grips.append(f'\t&"{name}": ['+", ".join(anchors)+"],")
    atlas.save(ASSETS/"caelan_action_poses.png")
    (ROOT/"caelan_grips.gd").write_text("extends RefCounted\n\n# Generated with the poses by tools/animate_caelan.py.\nconst FRAMES := {\n"+"\n".join(grips)+"\n}\n")

if __name__=="__main__":
    main()
