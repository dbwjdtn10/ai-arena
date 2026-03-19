"""AI Arena 픽셀아트 에셋 생성기"""
from PIL import Image, ImageDraw
import os
import struct
import wave
import math
import random

BASE = os.path.join(os.path.dirname(__file__), "..", "client", "assets")
SPRITES = os.path.join(BASE, "sprites")
BG = os.path.join(BASE, "backgrounds")
FX = os.path.join(BASE, "effects")
SFX = os.path.join(BASE, "sfx")
BGM_DIR = os.path.join(BASE, "bgm")

os.makedirs(SPRITES, exist_ok=True)
os.makedirs(BG, exist_ok=True)
os.makedirs(FX, exist_ok=True)
os.makedirs(SFX, exist_ok=True)
os.makedirs(BGM_DIR, exist_ok=True)

SCALE = 3  # 픽셀을 3배 확대해서 선명하게


def make_img(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def draw_pixel(draw, x, y, color, scale=SCALE):
    draw.rectangle([x * scale, y * scale, (x + 1) * scale - 1, (y + 1) * scale - 1], fill=color)


def draw_pixels(draw, pixels, ox, oy, color):
    for px, py in pixels:
        draw_pixel(draw, ox + px, oy + py, color)


# ============================================================
# 파이터 스프라이트시트 생성
# 프레임 크기: 32x32 픽셀 (x SCALE = 96x96 실제)
# 애니메이션: idle(4), walk(4), attack(4), hurt(2), block(2), cast(3) = 19 프레임
# ============================================================
def generate_fighter(name, body_color, accent_color, eye_color=(255, 255, 255)):
    FRAME_W, FRAME_H = 32, 32
    frames_per_row = {
        "idle": 4, "walk": 4, "attack": 4,
        "hurt": 2, "block": 2, "cast": 3, "stun": 2,
    }
    total_frames = sum(frames_per_row.values())
    cols = max(frames_per_row.values())
    rows = len(frames_per_row)

    sheet = make_img(cols * FRAME_W * SCALE, rows * FRAME_H * SCALE)
    draw = ImageDraw.Draw(sheet)

    dark_body = tuple(max(0, c - 40) for c in body_color)
    skin = (235, 200, 160)
    dark_skin = (200, 165, 130)
    outline = (40, 40, 50)

    def draw_base_body(fx, fy, leg_offset=0, arm_l=0, arm_r=0, squish=0):
        ox, oy = fx * FRAME_W, fy * FRAME_H

        # 다리 (legs)
        leg_y = 24 + squish
        draw_pixels(draw, [(12 - leg_offset, leg_y), (12 - leg_offset, leg_y + 1)], ox, oy, dark_body)
        draw_pixels(draw, [(19 + leg_offset, leg_y), (19 + leg_offset, leg_y + 1)], ox, oy, dark_body)
        # 발
        draw_pixels(draw, [(11 - leg_offset, leg_y + 2), (12 - leg_offset, leg_y + 2)], ox, oy, outline)
        draw_pixels(draw, [(19 + leg_offset, leg_y + 2), (20 + leg_offset, leg_y + 2)], ox, oy, outline)

        # 몸통 (body)
        body_y = 16 - squish
        for y in range(body_y, body_y + 8):
            for x in range(12, 20):
                draw_pixel(draw, ox + x, oy + y, body_color)
        # 몸통 아웃라인
        for y in range(body_y, body_y + 8):
            draw_pixel(draw, ox + 11, oy + y, outline)
            draw_pixel(draw, ox + 20, oy + y, outline)
        for x in range(11, 21):
            draw_pixel(draw, ox + x, oy + body_y - 1, outline)

        # 벨트
        for x in range(12, 20):
            draw_pixel(draw, ox + x, oy + body_y + 6, accent_color)

        # 팔 (arms)
        arm_y = 17 - squish
        # 왼팔
        draw_pixels(draw, [(10, arm_y + arm_l), (10, arm_y + 1 + arm_l), (10, arm_y + 2 + arm_l)], ox, oy, skin)
        draw_pixel(draw, ox + 10, oy + arm_y + 3 + arm_l, dark_skin)
        # 오른팔
        draw_pixels(draw, [(21, arm_y + arm_r), (21, arm_y + 1 + arm_r), (21, arm_y + 2 + arm_r)], ox, oy, skin)
        draw_pixel(draw, ox + 21, oy + arm_y + 3 + arm_r, dark_skin)

        # 머리 (head)
        head_y = 8 - squish
        for y in range(head_y, head_y + 8):
            for x in range(13, 19):
                draw_pixel(draw, ox + x, oy + y, skin)
        # 머리 아웃라인
        for x in range(13, 19):
            draw_pixel(draw, ox + x, oy + head_y - 1, outline)
        for y in range(head_y - 1, head_y + 8):
            draw_pixel(draw, ox + 12, oy + y, outline)
            draw_pixel(draw, ox + 19, oy + y, outline)

        # 눈
        draw_pixel(draw, ox + 14, oy + head_y + 3, eye_color)
        draw_pixel(draw, ox + 17, oy + head_y + 3, eye_color)

        # 머리카락/헬멧
        for x in range(13, 19):
            draw_pixel(draw, ox + x, oy + head_y, accent_color)
            draw_pixel(draw, ox + x, oy + head_y + 1, accent_color)

    # --- Idle (row 0) ---
    for i in range(4):
        bob = [0, -1, 0, 1][i]
        draw_base_body(i, 0, squish=bob)

    # --- Walk (row 1) ---
    for i in range(4):
        leg = [0, 1, 0, -1][i]
        draw_base_body(i, 1, leg_offset=leg)

    # --- Attack (row 2) ---
    for i in range(4):
        if i == 0:
            draw_base_body(i, 2, arm_r=-2)
        elif i == 1:
            draw_base_body(i, 2, arm_r=-4)
            # 주먹 이펙트
            ox, oy = i * FRAME_W, 2 * FRAME_H
            draw_pixels(draw, [(23, 13), (24, 13), (25, 13), (24, 12), (24, 14)], ox, oy, accent_color)
        elif i == 2:
            draw_base_body(i, 2, arm_r=-3)
            ox, oy = i * FRAME_W, 2 * FRAME_H
            draw_pixels(draw, [(24, 14), (25, 14), (26, 14)], ox, oy, (255, 255, 200))
        else:
            draw_base_body(i, 2, arm_r=0)

    # --- Hurt (row 3) ---
    for i in range(2):
        draw_base_body(i, 3, arm_l=1, arm_r=1)
        ox, oy = i * FRAME_W, 3 * FRAME_H
        # X 눈
        draw_pixel(draw, ox + 14, oy + 11, (255, 80, 80))
        draw_pixel(draw, ox + 17, oy + 11, (255, 80, 80))

    # --- Block (row 4) ---
    for i in range(2):
        draw_base_body(i, 4, arm_l=-2, arm_r=-2, squish=1)
        ox, oy = i * FRAME_W, 4 * FRAME_H
        # 방패 이펙트
        shield_c = (150, 200, 255) if i == 0 else (120, 170, 230)
        for y in range(14, 22):
            draw_pixel(draw, ox + 9, oy + y, shield_c)
            draw_pixel(draw, ox + 22, oy + y, shield_c)

    # --- Cast (row 5) ---
    for i in range(3):
        draw_base_body(i, 5, arm_l=-3, arm_r=-3)
        ox, oy = i * FRAME_W, 5 * FRAME_H
        # 마법 이펙트 (손 위에 빛)
        glow = [(255, 200, 50), (255, 150, 30), (255, 100, 10)][i]
        r = i + 1
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if abs(dx) + abs(dy) <= r:
                    draw_pixel(draw, ox + 16 + dx, oy + 10 + dy, glow)

    # --- Stun (row 6) ---
    for i in range(2):
        draw_base_body(i, 6, squish=1)
        ox, oy = i * FRAME_W, 6 * FRAME_H
        # 별 이펙트
        star_c = (255, 255, 100)
        star_x = 14 + i * 2
        draw_pixels(draw, [(star_x, 5), (star_x + 3, 5), (star_x + 1, 4), (star_x + 2, 6)], ox, oy, star_c)

    sheet.save(os.path.join(SPRITES, f"{name}.png"))
    print(f"  [OK] {name}.png ({sheet.width}x{sheet.height})")


# ============================================================
# 파이어볼 스프라이트시트 (4프레임 애니메이션)
# ============================================================
def generate_fireball():
    FRAME_W, FRAME_H = 16, 16
    frames = 4
    sheet = make_img(frames * FRAME_W * SCALE, FRAME_H * SCALE)
    draw = ImageDraw.Draw(sheet)

    colors = [
        (255, 200, 50),   # 중심 (밝은 노란)
        (255, 140, 30),   # 중간 (주황)
        (255, 80, 10),    # 외곽 (빨간 주황)
        (200, 40, 0),     # 꼬리 (어두운 빨강)
    ]

    for f in range(frames):
        ox = f * FRAME_W
        oy = 0
        offset = f % 2

        # 외곽 불꽃
        for px, py in [(6, 5 + offset), (9, 5 - offset), (5, 8), (10, 8), (6, 11 - offset), (9, 11 + offset)]:
            draw_pixel(draw, ox + px, oy + py, colors[2])

        # 중간 불꽃
        for px, py in [(7, 6), (8, 6), (6, 7 + offset), (9, 7 - offset), (7, 9), (8, 9), (6, 9), (9, 9)]:
            draw_pixel(draw, ox + px, oy + py, colors[1])

        # 중심
        for px, py in [(7, 7), (8, 7), (7, 8), (8, 8)]:
            draw_pixel(draw, ox + px, oy + py, colors[0])

        # 꼬리 파티클
        tail_x = 4 - f % 2
        draw_pixel(draw, ox + tail_x, oy + 7 + offset, colors[3])
        draw_pixel(draw, ox + tail_x - 1, oy + 8 - offset, colors[3])

    sheet.save(os.path.join(SPRITES, "fireball.png"))
    print(f"  [OK] fireball.png ({sheet.width}x{sheet.height})")


# ============================================================
# 히트 이펙트 스프라이트시트 (5프레임)
# ============================================================
def generate_hit_effect():
    FRAME_W, FRAME_H = 24, 24
    frames = 5
    sheet = make_img(frames * FRAME_W * SCALE, FRAME_H * SCALE)
    draw = ImageDraw.Draw(sheet)

    for f in range(frames):
        ox = f * FRAME_W
        oy = 0
        r = f + 1
        alpha = max(50, 255 - f * 50)
        color = (255, 255, 200, alpha)

        cx, cy = 12, 12
        # 방사형 파티클
        for angle_idx in range(8):
            angle = angle_idx * 45
            rad = math.radians(angle)
            for d in range(r, r + 2):
                px = int(cx + math.cos(rad) * d)
                py = int(cy + math.sin(rad) * d)
                if 0 <= px < FRAME_W and 0 <= py < FRAME_H:
                    draw_pixel(draw, ox + px, oy + py, color)

        # 중심 빛 (처음 프레임만)
        if f < 3:
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    draw_pixel(draw, ox + cx + dx, oy + cy + dy, (255, 255, 255, alpha))

    sheet.save(os.path.join(FX, "hit.png"))
    print(f"  [OK] hit.png ({sheet.width}x{sheet.height})")


# ============================================================
# 스턴 이펙트 (별 회전, 4프레임)
# ============================================================
def generate_stun_effect():
    FRAME_W, FRAME_H = 32, 16
    frames = 4
    sheet = make_img(frames * FRAME_W * SCALE, FRAME_H * SCALE)
    draw = ImageDraw.Draw(sheet)

    for f in range(frames):
        ox = f * FRAME_W
        oy = 0
        for star_i in range(3):
            angle = (f * 30 + star_i * 120) % 360
            rad = math.radians(angle)
            sx = int(16 + math.cos(rad) * 6)
            sy = int(8 + math.sin(rad) * 4)
            color = (255, 255, 100)
            # 작은 4방향 별
            draw_pixel(draw, ox + sx, oy + sy, color)
            draw_pixel(draw, ox + sx - 1, oy + sy, (255, 200, 50))
            draw_pixel(draw, ox + sx + 1, oy + sy, (255, 200, 50))
            draw_pixel(draw, ox + sx, oy + sy - 1, (255, 200, 50))
            draw_pixel(draw, ox + sx, oy + sy + 1, (255, 200, 50))

    sheet.save(os.path.join(FX, "stun.png"))
    print(f"  [OK] stun.png ({sheet.width}x{sheet.height})")


# ============================================================
# 슬래시 이펙트 (3프레임)
# ============================================================
def generate_slash_effect():
    FRAME_W, FRAME_H = 32, 32
    frames = 3
    sheet = make_img(frames * FRAME_W * SCALE, FRAME_H * SCALE)
    draw = ImageDraw.Draw(sheet)

    for f in range(frames):
        ox = f * FRAME_W
        oy = 0
        alpha = max(80, 255 - f * 80)

        # 호 그리기
        arc_points = []
        start_angle = -60 + f * 40
        for a in range(start_angle, start_angle + 80, 5):
            rad = math.radians(a)
            r = 10 + f
            px = int(16 + math.cos(rad) * r)
            py = int(16 + math.sin(rad) * r)
            arc_points.append((px, py))

        color = (230, 230, 255, alpha)
        for px, py in arc_points:
            if 0 <= px < FRAME_W and 0 <= py < FRAME_H:
                draw_pixel(draw, ox + px, oy + py, color)
                # 두께
                if 0 <= px + 1 < FRAME_W:
                    draw_pixel(draw, ox + px + 1, oy + py, (200, 200, 255, alpha // 2))

    sheet.save(os.path.join(FX, "slash.png"))
    print(f"  [OK] slash.png ({sheet.width}x{sheet.height})")


# ============================================================
# 아레나 배경
# ============================================================
def generate_arena_bg():
    W, H = 1024, 768
    img = Image.new("RGBA", (W, H), (25, 28, 40))
    draw = ImageDraw.Draw(img)

    # 바닥 타일 패턴
    tile_size = 48
    for ty in range(0, H, tile_size):
        for tx in range(0, W, tile_size):
            is_dark = ((tx // tile_size) + (ty // tile_size)) % 2 == 0
            c = (35, 40, 55) if is_dark else (40, 45, 62)
            draw.rectangle([tx, ty, tx + tile_size - 1, ty + tile_size - 1], fill=c)
            # 타일 경계선
            draw.line([tx, ty, tx + tile_size - 1, ty], fill=(50, 55, 70), width=1)
            draw.line([tx, ty, tx, ty + tile_size - 1], fill=(50, 55, 70), width=1)

    # 아레나 원형 마킹
    cx, cy = W // 2, H // 2
    for r in [200, 150, 80]:
        for angle in range(0, 360, 2):
            rad = math.radians(angle)
            px = int(cx + math.cos(rad) * r)
            py = int(cy + math.sin(rad) * r)
            if 0 <= px < W and 0 <= py < H:
                draw.point((px, py), fill=(60, 65, 85))
                draw.point((px + 1, py), fill=(60, 65, 85))

    # 외곽 테두리 (밝은 선)
    border = 20
    draw.rectangle([border, border, W - border, H - border], outline=(80, 85, 110), width=3)

    # 코너 장식
    corner_size = 30
    corners = [(border, border), (W - border - corner_size, border),
               (border, H - border - corner_size), (W - border - corner_size, H - border - corner_size)]
    for cx, cy in corners:
        draw.rectangle([cx, cy, cx + corner_size, cy + corner_size], outline=(100, 105, 140), width=2)

    img.save(os.path.join(BG, "arena.png"))
    print(f"  [OK] arena.png ({W}x{H})")


# ============================================================
# 효과음 생성 (WAV)
# ============================================================
def make_wav(filename, samples, sample_rate=22050):
    path = os.path.join(SFX, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        data = b""
        for s in samples:
            v = max(-32767, min(32767, int(s * 32767)))
            data += struct.pack("<h", v)
        wf.writeframes(data)
    print(f"  [OK] {filename}")


def gen_sfx_hit():
    sr = 22050
    dur = 0.12
    samples = []
    for i in range(int(sr * dur)):
        t = i / sr
        env = max(0, 1.0 - t / dur)
        noise = random.uniform(-1, 1)
        tone = math.sin(2 * math.pi * 300 * t) * 0.3
        samples.append((noise * 0.5 + tone) * env * 0.8)
    make_wav("hit.wav", samples)


def gen_sfx_slash():
    sr = 22050
    dur = 0.15
    samples = []
    for i in range(int(sr * dur)):
        t = i / sr
        freq = 800 - (t / dur) * 600
        env = max(0, 1.0 - t / dur) ** 0.5
        s = math.sin(2 * math.pi * freq * t) * 0.3 + random.uniform(-1, 1) * 0.2
        samples.append(s * env * 0.7)
    make_wav("slash.wav", samples)


def gen_sfx_fireball():
    sr = 22050
    dur = 0.3
    samples = []
    for i in range(int(sr * dur)):
        t = i / sr
        freq = 200 + (t / dur) * 600
        env = max(0, 1.0 - t / dur) ** 0.3
        s = math.sin(2 * math.pi * freq * t) * 0.5 + math.sin(2 * math.pi * freq * 2 * t) * 0.2
        samples.append(s * env * 0.6)
    make_wav("fireball.wav", samples)


def gen_sfx_stun():
    sr = 22050
    dur = 0.25
    samples = []
    for i in range(int(sr * dur)):
        t = i / sr
        freq = 600 - (t / dur) * 400
        env = max(0, 1.0 - t / dur)
        s = (math.sin(2 * math.pi * freq * t) > 0) * 2 - 1  # square wave
        s = s * 0.3 + math.sin(2 * math.pi * freq * 1.5 * t) * 0.2
        samples.append(s * env * 0.6)
    make_wav("stun.wav", samples)


def gen_sfx_dodge():
    sr = 22050
    dur = 0.12
    samples = []
    for i in range(int(sr * dur)):
        t = i / sr
        freq = 1000 - (t / dur) * 800
        env = max(0, 1.0 - t / dur) ** 2
        s = math.sin(2 * math.pi * freq * t) * 0.4
        samples.append(s * env * 0.5)
    make_wav("dodge.wav", samples)


def gen_sfx_block():
    sr = 22050
    dur = 0.15
    samples = []
    for i in range(int(sr * dur)):
        t = i / sr
        env = max(0, 1.0 - t / dur) ** 0.5
        s = (math.sin(2 * math.pi * 800 * t) * 0.3
             + math.sin(2 * math.pi * 1200 * t) * 0.2
             + math.sin(2 * math.pi * 2000 * t) * 0.1)
        samples.append(s * env * 0.7)
    make_wav("block.wav", samples)


def gen_sfx_victory():
    sr = 22050
    notes = [523.3, 659.3, 784.0, 1047.0]  # C5, E5, G5, C6
    samples = []
    for note_i, freq in enumerate(notes):
        note_dur = 0.15
        for i in range(int(sr * note_dur)):
            t = i / sr
            env = max(0, 1.0 - t / note_dur) ** 0.3
            s = math.sin(2 * math.pi * freq * t) * 0.5
            samples.append(s * env * 0.7)
    make_wav("victory.wav", samples)


def gen_sfx_countdown():
    sr = 22050
    dur = 0.12
    samples = []
    for i in range(int(sr * dur)):
        t = i / sr
        env = max(0, 1.0 - t / dur)
        s = math.sin(2 * math.pi * 440 * t) * 0.5
        samples.append(s * env * 0.6)
    make_wav("countdown.wav", samples)


def gen_sfx_go():
    sr = 22050
    dur = 0.25
    samples = []
    for i in range(int(sr * dur)):
        t = i / sr
        env = max(0, 1.0 - t / dur) ** 0.3
        s = math.sin(2 * math.pi * 880 * t) * 0.4 + math.sin(2 * math.pi * 1320 * t) * 0.2
        samples.append(s * env * 0.6)
    make_wav("go.wav", samples)


# ============================================================
# BGM 생성 (30초 루프)
# ============================================================
def generate_bgm():
    sr = 22050
    bpm = 140
    beat_dur = 60.0 / bpm
    total_dur = 30.0  # 30초 루프
    total_samples = int(sr * total_dur)

    bass_notes = [110, 130.8, 146.8, 164.8, 146.8, 130.8]  # Am 진행
    melody_notes = [440, 523.3, 587.3, 659.3, 784, 659.3, 587.3, 523.3]

    samples = [0.0] * total_samples

    for i in range(total_samples):
        t = i / sr
        beat = t / beat_dur
        measure_beat = beat % 16

        s = 0.0

        # 킥 드럼 (매 비트)
        beat_t = t % beat_dur
        if beat_t < 0.08:
            kick_env = max(0, 1.0 - beat_t / 0.08)
            kick_freq = 150 * (1.0 - beat_t / 0.08 * 0.5)
            s += math.sin(2 * math.pi * kick_freq * beat_t) * kick_env * 0.25

        # 하이햇 (오프비트)
        half_beat_t = (t + beat_dur / 2) % beat_dur
        if half_beat_t < 0.03:
            s += random.uniform(-1, 1) * max(0, 1.0 - half_beat_t / 0.03) * 0.08

        # 베이스 (2비트마다 변경)
        bass_idx = int(beat / 4) % len(bass_notes)
        bass_freq = bass_notes[bass_idx]
        bass_env = 0.15
        square = 1.0 if math.sin(2 * math.pi * bass_freq * t) > 0 else -1.0
        s += square * bass_env

        # 멜로디 (2비트마다, 짧은 노트)
        if int(beat) % 2 == 0:
            mel_idx = int(beat / 2) % len(melody_notes)
            mel_freq = melody_notes[mel_idx]
            note_t = t % (beat_dur * 2)
            if note_t < beat_dur * 0.8:
                mel_env = max(0, 1.0 - note_t / (beat_dur * 0.8)) ** 0.5 * 0.12
                s += math.sin(2 * math.pi * mel_freq * t) * mel_env

        samples[i] = max(-0.9, min(0.9, s))

    make_wav("battle_bgm.wav", samples, sr)


# ============================================================
# 메인
# ============================================================
if __name__ == "__main__":
    print("=== AI Arena 에셋 생성기 ===\n")

    print("[스프라이트]")
    generate_fighter("fighter_p1", (70, 130, 255), (50, 90, 200), (255, 255, 255))
    generate_fighter("fighter_p2", (255, 80, 80), (200, 50, 50), (255, 255, 255))
    generate_fireball()

    print("\n[이펙트]")
    generate_hit_effect()
    generate_stun_effect()
    generate_slash_effect()

    print("\n[배경]")
    generate_arena_bg()

    print("\n[효과음]")
    gen_sfx_hit()
    gen_sfx_slash()
    gen_sfx_fireball()
    gen_sfx_stun()
    gen_sfx_dodge()
    gen_sfx_block()
    gen_sfx_victory()
    gen_sfx_countdown()
    gen_sfx_go()

    print("\n[BGM]")
    generate_bgm()

    print("\n=== 완료! ===")
