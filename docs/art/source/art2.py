"""Companions and enemies (original pixel art). Uses palette/Canvas from art.py."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art import Canvas, P
from PIL import Image

BODY = """
.....HHHHHH.....
....HHHHHHHH....
....HffffffH....
....ffKffKff....
....ffffffff....
.....ffFFff.....
....CCCCCCCC....
...CCCCCCCCCC...
...fCCCCCCCCf...
...fCCCDDCCCf...
....CCCCCCCC....
....DDDDDDDD....
....LLLLLLLL....
.....LL..LL.....
.....LL..LL.....
....SSS..SSS....
"""


def person(H, C, D, L='n', S='n', skin='f', skin_d='F', overlays=(), y0=4, body=BODY):
    c = Canvas(16, 24)
    m = {'H': H, 'C': C, 'D': D, 'L': L, 'S': S, 'f': skin, 'F': skin_d, 'K': 'K'}
    for y, row in enumerate(body.strip('\n').split('\n')):
        for x, ch in enumerate(row):
            if ch in m and m[ch]:
                c.set(x, y0 + y, m[ch])
    for (x, y, s) in overlays:
        c.art(x, y, s)
    return c


def companions():
    R = {}
    # 볼크: 대장장이, 갈색 수염, 가죽 앞치마, 망치
    R['volk'] = person('n', 'W', 'w', overlays=[
        (5, 9, "nnnnnn"), (6, 10, "nnnn"),
        (5, 11, ".wwwwww."), (5, 12, "wwwwww"), (5, 13, "wwwwww"),
        (13, 9, "ddd\nddd\n.w.\n.w.\n.w.")])
    # 리라: 사냥꾼, 붉은 머리, 초록 두건, 활
    R['lira'] = person('R', 'G', 'g', overlays=[
        (4, 3, "gggggggg"), (3, 4, "g"), (12, 4, "g"),
        (0, 9, ".w\nw.\nw.\nw.\nw.\n.w"), (1, 10, "b\nb\nb\nb")])
    # 핀치: 세무관, 동그란 안경, 갈색 코트, 장부
    R['finch'] = person('B', 'h', 'o', overlays=[
        (4, 7, "mOm.mOm"),
        (12, 13, "rrr\nrbr\nrrr")])
    # 마르타: 요리사, 올린 머리, 흰 앞치마, 식칼
    R['martha'] = person('B', 'a', 'A', overlays=[
        (6, 2, "BBBB"), (6, 3, "BB"),
        (5, 11, "bbbbbb"), (5, 12, "bbbbbb"), (5, 13, "bbbbbb"), (5, 14, "bbbbbb"),
        (13, 11, "M\nM\nn")])
    # 루: 늑대 아이, 회색 귀, 털옷, 작음
    R['lu'] = person('T', 'h', 'n', skin='f', y0=6, overlays=[
        (4, 4, "S......S"), (4, 5, "SS....SS"),
        (12, 18, "TT\n.T")])
    # 오스릭: 연금술사, 고글, 초록 코트, 물약
    R['osric'] = person('W', 'u', 'g', overlays=[
        (4, 6, "OOOOOOOO"), (5, 7, "e.e"), (9, 7, "e.e"),
        (12, 12, ".n.\nbGb\nGLG\n.G.")])
    # 아벨: 사제, 금발, 흰 사제복, 금장식
    R['abel'] = person('O', 'b', 'B', L='b', S='n', overlays=[
        (7, 10, "OO"), (6, 11, "OOOO"), (7, 12, "OO"), (7, 13, "OO"),
        (4, 17, "bbbbbbbb"), (4, 18, "bbbbbbbb")])
    # 가렛: 용병, 투구, 갑옷, 큰 도끼
    R['garet'] = person('m', 'm', 'd', L='d', S='a', overlays=[
        (4, 4, "dmmmmmmd"), (4, 5, "d"), (11, 5, "d"),
        (5, 11, "MMMMMM"),
        (0, 7, "MM..\nMMMw\nMM.w\n...w\n...w\n...w\n...w")])
    # 니엘: 마법사, 보라 두건, 로브, 수정 지팡이
    R['niel'] = person('p', 'p', 'a', L='p', S='a', overlays=[
        (4, 3, ".pppppp."), (3, 4, "pppppppppp"), (3, 5, "p"), (12, 5, "p"),
        (4, 17, "pppppppp"), (4, 18, "pppppppp"),
        (13, 4, "X\nP\nw\nw\nw\nw\nw\nw\nw\nw\nw\nw")])
    return R


def wolf(body='s', light='S', eye='O', collar=None, w=24, h=16):
    c = Canvas(w, h)
    c.art(0, 0, """
........................
..................SS....
.................SSSS...
..sss...........SSSSSs..
.ssSSs.........SSSOSSSs.
...sSSSSSSSSSSSSSSSSSSSs
....sSSSSSSSSSSSSSSsssK.
....sSSSSSSSSSSSSSSs....
....sssSSSSSSSSSSsss....
.....ss.ss....ss.ss.....
.....ss.ss....ss.ss.....
.....ss.ss....ss.ss.....
....sss.sss..sss.sss....
........................
""".replace('S', light).replace('s', body).replace('O', eye))
    if collar:
        c.rect(14, 5, 14, 8, collar); c.set(14, 9, 'O')
    return c


def ash_fang():
    c = Canvas(32, 24)
    c.art(0, 0, """
................................
.......................TT.......
......................TTTT..T...
.....................TTTTTTTT...
..ss................TTTTTTTTTs..
.sTTs..............TTTTRTTTTTTs.
..sTTs..........TTTTTTTTTTTTTTTs
...sTTTTTTTTTTTTTTTTTTTTTTTbTbTK
....sTTTTTTTTTTTTTTTTTTTTsbsbs..
....sTTTTTTTTTTTTTTTTTTTTs......
....sTTTTTTTTTTTTTTTTTTTs.......
....ssTTTTTTTTTTTTTTTTTss.......
.....ssTTTTTTTTTTTTTTss.........
.....sss.sss.....sss.sss........
.....sss.sss.....sss.sss........
.....sss.sss.....sss.sss........
.....sss.sss.....sss.sss........
....ssss.ssss...ssss.ssss.......
................................
""")
    c.rect(18, 7, 18, 11, 'O'); c.set(18, 12, 'M')
    for (x, y) in ((8, 6), (12, 7), (16, 6)):
        c.set(x, y, 'S')
    return c


def enemies():
    E = {}
    # 도적: 빨간 두건, 얼굴 가리개, 단검
    E['bandit'] = person('R', 'w', 'n', overlays=[
        (4, 4, "RRRRRRRR"), (3, 5, "R"),
        (4, 8, "aaaaaaaa"), (5, 9, "aaaaaa"),
        (13, 12, "M\nM\nn")])
    # 도적 궁수: 갈색 두건, 활
    E['bandit_archer'] = person('n', 'h', 'n', overlays=[
        (4, 3, "nnnnnnnn"), (3, 4, "n"), (12, 4, "n"),
        (4, 8, "aaaaaaaa"),
        (0, 9, ".w\nw.\nw.\nw.\nw.\n.w"), (1, 10, "b\nb\nb\nb")])
    # 도적 회계: 핀치와 같은 사람 (영입 전), 장부를 껴안음
    E['bandit_accountant'] = person('B', 'h', 'o', overlays=[
        (4, 7, "mOm.mOm"), (5, 13, "rrrrr\nrbbbr\nrrrrr")])
    # 마을 사제: 대머리, 갈색 수도복, 성수병
    E['priest'] = person('f', 'h', 'o', L='h', overlays=[
        (5, 4, "ffffff"),
        (4, 17, "hhhhhhhh"), (4, 18, "hhhhhhhh"),
        (7, 11, "bb"), (6, 12, "bbbb"), (7, 13, "bb"),
        (13, 12, ".b\nbeb\nbeb")])
    # 은도끼 수도사: 검은 두건, 은도끼
    E['silver_monk'] = person('a', 'a', 'A', L='a', S='a', overlays=[
        (4, 3, ".aaaaaa."), (3, 4, "aaaaaaaaaa"), (3, 5, "a"), (12, 5, "a"), (3, 6, "a"), (12, 6, "a"),
        (4, 17, "aaaaaaaa"), (4, 18, "aaaaaaaa"),
        (12, 7, ".MMM\nMMMM\n.MMw\n...w\n...w\n...w\n...w")])
    E['wolf'] = wolf()
    E['sigil_wolf'] = wolf(body='a', light='A', eye='R', collar='O')
    E['ash_fang'] = ash_fang()
    return E


def main(out):
    os.makedirs(f'{out}/companions', exist_ok=True)
    os.makedirs(f'{out}/enemies', exist_ok=True)
    C = {k: v.image() for k, v in companions().items()}
    E = {k: v.image() for k, v in enemies().items()}
    for k, im in C.items():
        im.save(f'{out}/companions/{k}.png')
    for k, im in E.items():
        im.save(f'{out}/enemies/{k}.png')
    BG = (58, 44, 34, 255)
    for name, items, cell in (('companions', C, 24), ('enemies', E, 36)):
        sheet = Image.new('RGBA', (len(items) * cell, 28), BG)
        for i, im in enumerate(items.values()):
            sheet.alpha_composite(im, (i * cell + (cell - im.width) // 2, 28 - im.height - 2))
        sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save(f'{out}/preview_{name}.png')
    return C, E


if __name__ == '__main__':
    main(sys.argv[1])
