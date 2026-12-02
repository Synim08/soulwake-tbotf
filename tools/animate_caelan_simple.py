"""Build the simplified Caelan atlas from the approved 24 × 34 pixel design."""
from pathlib import Path
import re
from PIL import Image, ImageDraw

ink = '#282321'
hair, hair_light = '#51382b', '#795238'
skin, skin_shade = '#edbe83', '#c68c58'
green, green_light = '#24534a', '#4a7a65'
linen, leather, pants, gold = '#dbc296', '#875c3e', '#4a3730', '#c29a53'
ROOT = Path(__file__).resolve().parents[1] / "juego/realtime"
ATLAS_DIR = ROOT / "assets/caelan_simple"
SCALE = 2  # whole-pixel upscale: every design pixel is 2 × 2, so no pixel looks thicker than its neighbour
TOP_ROW = 0  # rows 0..31 fit the 64 px cell exactly (hair reaches row 0 at the top of a running stride)

# The authored hand positions use the same frame order as the combat clips.
ATTACK_HANDS = {
    "light_first": [(13,23),(9,16),(22,18),(20,20),(17,23),(13,23)],
    "light_second": [(13,24),(8,21),(13,14),(22,18),(20,20),(16,23),(13,23)],
    "heavy": [(13,23),(9,17),(8,9),(10,7),(22,17),(21,22),(17,24),(13,23)],
}
ACTION_HANDS = {
    "guard": [(12,23),(15,20),(17,17),(17,16)],
    "guard_step": [(17,17),(17,16),(17,17),(17,16)],
    "guard_break": [(17,16),(14,12),(10,14),(9,18),(11,22),(12,23)],
    "drink": [(12,23),(14,21),(15,17),(17,13),(17,12),(15,18),(12,23)],
    "pulse": [(12,23),(10,19),(22,17),(21,19),(13,23)],
    "hurt": [(12,23),(9,18),(10,21),(12,23)],
}
# Upper-body lean per frame, in design pixels toward the facing (negative = back).
# Side views shift the torso; front/back views dip it one pixel instead.
LEAN = {
    "light_first": [0,-1,1,1,0,0],
    "light_second": [0,-1,0,1,1,0,0],
    "heavy": [0,-1,-1,-1,2,1,1,0],
    "pulse": [0,-1,1,1,0],
    "hurt": [0,-2,-1,0],
    "guard_break": [0,-1,-2,-1,0,0],
}
MOVEMENT_FRAMES = {
    "start": (0, 7, 0),
    "stop": (1, 2, 0),
    "turn": (7, 2, 0),
    "backstep": (6, 4, 2, 0),
    "sidestep": (0, 2, 4, 6),
    "guard_step": (0, 2, 4, 6),
}

def sprite(facing, frame, action):
    side = facing in ("left", "right")
    back = facing == "back"
    running = action == "run" or action in MOVEMENT_FRAMES
    stride = MOVEMENT_FRAMES.get(action, (0,1,2,3,4,5,6,7))[frame] if running else 0
    hand_keys = ATTACK_HANDS.get(action) or ACTION_HANDS.get(action)
    hand = hand_keys[frame] if hand_keys else None
    image = Image.new('RGBA', (24, 34))
    draw = ImageDraw.Draw(image)
    rise = (0, 1, 2, 1)[stride % 4] if running else (0, 0, 1, 1)[frame % 4]
    lean = LEAN[action][frame] if action in LEAN else 0
    dx = lean if side else 0
    if lean and not side:
        rise -= 1
    def shape(points, color, border=ink):
        draw.polygon(points, fill=color, outline=border)
    def upper(points, color, border=ink):
        shape([(x+dx, y-rise) for x,y in points], color, border)
    def action_arm(shoulder, target):
        x, y = target
        elbow = ((shoulder[0]+x)//2, (shoulder[1]+y)//2+1)
        path = [(a+dx, b-rise) for a,b in (shoulder, elbow, target)]
        draw.line(path, fill=ink, width=5)
        draw.line(path, fill=linen, width=3)
        upper([(x-1,y-1),(x+1,y-1),(x+1,y+1),(x-1,y+1)],skin)
        if action == "drink" and frame in (2, 3, 4):
            draw.rectangle((x+dx,y-3-rise,x+2+dx,y+1-rise),fill="#a45545",outline=ink)
            draw.point((x+1+dx,y-3-rise),fill=gold)
    def side_leg(hip, knee, foot, near):
        hx,hy=hip; kx,ky=knee; fx,fy=foot
        shape([(hx-2,hy),(hx+2,hy),(kx+2,ky),(fx+1,fy-2),
               (fx-2,fy-2),(kx-2,ky),(hx-2,hy+2)], pants if near else ink)
        shape([(fx-2,fy-3),(fx+1,fy-3),(fx+3,fy-1),
               (fx+3,fy),(fx-2,fy)], leather if near else pants)
        if near:
            draw.line([(hx+1,hy+1),(kx+1,ky)], fill=leather)
    if side:
        foot_pairs = [
            ((8,27),(17,31)), ((8,26),(16,31)), ((10,27),(14,31)), ((14,27),(11,31)),
            ((17,31),(8,27)), ((16,31),(8,26)), ((14,31),(10,27)), ((11,31),(14,27)),
        ]
        far, near=foot_pairs[stride] if running else ((11,31),(14,31))
        side_leg((11,23-rise),((11+far[0])//2+1,far[1]-4),far,False)
        upper([(10,14),(12,15),(10,22),(8,27),(3 if running else 6,27),(5,22),(7,17)],green)
        upper([(7,18),(9,18),(7,24),(5 if running else 7,25)],green_light,None)
        side_leg((13,23-rise),((13+near[0])//2+1,near[1]-4),near,True)
        upper([(9,15),(15,15),(16,20),(16,24),(10,24),(8,21)],linen)
        upper([(10,21),(16,21),(16,23),(10,23)],leather,None)
        hand_x = (11,12,14,15,14,12,10,10)[stride] if running else 12
        wrist_y = (22,21,21,20,20,21,22,22)[stride] if running else 23
        if hand is None:
            upper([(11,16),(14,17),(hand_x+1,wrist_y-1),(hand_x+1,wrist_y+1),
                   (hand_x-1,wrist_y+1),(10,19)],linen)
            upper([(hand_x-1,wrist_y-1),(hand_x+1,wrist_y-1),(hand_x+1,wrist_y+1),
                   (hand_x-1,wrist_y+1)],skin,ink)
        upper([(9,13),(16,13),(16,15),(12,17),(8,15)],green)
        upper([(8,6),(16,5),(19,8),(19,11),(18,12),(15,14),(10,14),(7,11)],skin)
        upper([(6,8),(7,5),(9,4),(9,3),(12,3),(13,2),(17,3),(19,5),
               (20,8),(17,10),(17,8),(14,10),(12,9),(11,12),(8,12),(7,10)],hair)
        upper([(8,6),(11,4),(16,4),(18,6),(14,5),(11,6),(9,8)],hair_light,None)
        draw.point((17+dx,10-rise),fill=ink)
        if hand:
            action_arm((12,17), hand)
        grip = hand or (hand_x, wrist_y)
        grip = (grip[0]+dx, grip[1])
        image = finish(image, action, frame)
        if facing == "left":
            image = image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            grip = (23-grip[0], grip[1])
        return image, (grip[0], grip[1]-rise)
    upper([(8,14),(16,14),(19,26),(17,29),(7,29),(5,26)],green)
    lifts = (0, 0, 0, 1, 2, 4, 3, 1)
    for index, x in enumerate((8,13)):
        foot = 31
        if running:
            foot -= lifts[(stride+index*4)%8]
        shape([(x,23),(x+4,23),(x+4,foot-2),(x+5,foot-1),(x+5,foot),(x,foot)],pants)
        draw.line((x+1,foot-2,x+3,foot-2),fill=leather)
    upper([(8,15),(16,15),(17,23),(15,25),(9,25),(7,23)],linen)
    for x in (5,16):
        if hand and x == (16 if back else 5):
            continue
        upper([(x+1,16),(x+3,17),(x+3,22),(x+2,23),(x,22),(x,19)],linen)
        upper([(x,21),(x+2,21),(x+2,23),(x,23)],skin)
    upper([(8,21),(16,21),(16,23),(8,23)],leather,None)
    draw.point((12,22-rise),fill=gold)
    upper([(7,13),(17,13),(16,15),(13,17),(9,16)],green)
    upper([(7,7),(17,7),(18,11),(16,14),(9,14),(6,11)],skin)
    upper([(6,6),(8,4),(9,3),(12,3),(13,2),(16,3),(19,5),(20,8),
           (18,10),(16,9),(15,7),(13,9),(11,8),(9,11),(7,11),(5,9)],hair)
    upper([(7,7),(10,4),(15,4),(17,5),(13,5),(10,6),(9,8)],hair_light,None)
    if back:
        upper([(7,7),(17,6),(18,10),(16,14),(9,14),(6,11)],hair)
        upper([(8,8),(11,6),(16,6),(17,8),(12,7),(9,9)],hair_light,None)
        upper([(7,14),(17,14),(18,23),(17,27),(7,27),(6,24)],green)
        upper([(8,15),(16,15),(14,17),(10,17)],green_light,None)
        upper([(12,20),(14,22),(12,24),(10,22)],gold,None)
        draw.point((12,22-rise),fill=green)
    else:
        for x in (10,15):
            draw.line((x,10-rise,x,11-rise),fill=ink)
        draw.line((11,13-rise,13,13-rise),fill=skin_shade)
    grip_x, grip_y = hand or (13,23)
    grip = (grip_x if back else 23-grip_x, grip_y)
    if hand:
        action_arm((16 if back else 7,17), grip)
    return finish(image, action, frame), (grip[0], grip[1]-rise)

def finish(image, action, frame):
    if action != "fall":
        return image
    angle = (0, 10, 25, 45, 65, 82, 90)[frame]
    pose = image.rotate(angle, resample=Image.Resampling.NEAREST, expand=True)
    pose = pose.crop(pose.getbbox())
    canvas = Image.new("RGBA", (24,34))
    if pose.width > canvas.width:
        canvas = Image.new("RGBA", (36,34))
    canvas.alpha_composite(pose, ((canvas.width-pose.width)//2, 32-pose.height))
    return canvas

def main():
    template = (ROOT/"caelan_simple_frames.tres").read_text(encoding="utf-8")
    regions = dict(re.findall(r'id="(frame_\d+_\d+)"\]\s*atlas = [^\n]+\nregion = Rect2\((\d+, \d+), 64, 64\)',template))
    clips = re.findall(r'"frames":\s*\[(.*?)\]\s*,\s*"loop":.*?"name": &"([^"]+)"',template,re.S)
    atlas = Image.new("RGBA",(1024,2176))
    grips = []
    for clip, name in clips:
        action,facing = name.rsplit("_",1)
        anchors = []
        for index, frame_id in enumerate(re.findall(r'SubResource\("(frame_\d+_\d+)"\)',clip)):
            frame, (hand_x,hand_y) = sprite(facing,index,action)
            frame_x,frame_y = map(int,regions[frame_id].split(", "))
            frame = frame.crop((0, TOP_ROW, frame.width, TOP_ROW+32))
            if frame.width > 32:  # the lying fall pose: keep only the figure, centred
                box = frame.getbbox()
                frame = frame.crop(((box[0]+box[2])//2-16, 0, (box[0]+box[2])//2+16, 32))
            offset_x = (64-frame.width*SCALE)//2
            atlas.alpha_composite(frame.resize((frame.width*SCALE,64),Image.Resampling.NEAREST),
                                  (frame_x+offset_x,frame_y))
            gx = int(offset_x+(hand_x+.5)*SCALE)
            gy = int((hand_y-TOP_ROW+.5)*SCALE)
            anchors.append(f"Vector2({gx}, {gy})")
        if action in ATTACK_HANDS:
            grips.append(f'\t&"{name}": ['+", ".join(anchors)+"],")
    ATLAS_DIR.mkdir(parents=True,exist_ok=True)
    atlas.save(ATLAS_DIR/"caelan_action_poses.png")
    (ROOT/"caelan_simple_grips.gd").write_text("extends RefCounted\n\n# Generated by tools/animate_caelan_simple.py.\nconst FRAMES := {\n"+"\n".join(grips)+"\n}\n",encoding="utf-8")

if __name__ == "__main__":
    main()


