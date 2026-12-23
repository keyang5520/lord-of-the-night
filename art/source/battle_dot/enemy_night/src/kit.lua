-- 동료 (hero_night)의 붓 · 옷 · 팔다리 부품을 그대로 불러 씀. 동료 파일은 읽기만 하고 안 고침.
-- 달라지는 것: 캔버스 크기 (강한 몹 = 큰 칸), 통째로 돌리기 XF (쓰러져 눕는 자세), 부품을 밖에서 부를 수 있게 local 을 뗌
local HERO = SRC.."../../hero_night/src/"
local function slurp(f) local h = assert(io.open(f, "r"), f); local s = h:read("a"); h:close(); return (s:gsub("\r", "")) end
local function swap(s, a, b) local i, j = s:find(a, 1, true); assert(i, "동료 스크립트가 바뀜: "..a); return s:sub(1,i-1)..b..s:sub(j+1) end
local function open(s) s = ("\n"..s):gsub("\nlocal function ", "\nfunction "):gsub("\nlocal ", "\n"); return s end
local function run(s, n) assert(load(s, n))() end
pi, abs = math.pi, math.abs
XF = nil          -- 픽셀 좌표 → 픽셀 좌표 (nil = 그대로)
-- 칸 크기 · 배율 · 발 기준점: 보통 = 동료와 같은 144x116 (54,108), 강한 몹 = 212x160 (92,150) 1.3배
CW, CH, CK, FX0, FY0 = 144, 116, 1, 54, 108
if BIG then CW, CH, CK, FX0, FY0 = 212, 160, 1.3, 92, 150 end
local ox, oy, g = FX0-32*1.5*CK, FY0-60*1.5*CK, 1.5*CK
local s = slurp(HERO.."brush.lua")
s = swap(s, "W, H, SS = 144, 116, 4", ("W, H, SS = %d, %d, 4"):format(CW, CH))
s = swap(s, "G, OX, OY = 1.5, 6, 18   --", ("G, OX, OY = %f, %f, %f --"):format(g, ox, oy))
s = swap(s, "G, OX, OY = 1.5, 6, 18 end", ("G, OX, OY = %f, %f, %f end"):format(g, ox, oy))
s = swap(s, "return {q[1]*1.5+6, q[2]*1.5+18} end", ("local x, y = q[1]*%f+%f, q[2]*%f+%f; if XF then x, y = XF(x, y) end; return {x, y} end"):format(g, ox, g, oy))
s = swap(s, "local X, Y = floor((x*G+OX)*SS), floor((y*G+OY)*SS)", "local X, Y = x*G+OX, y*G+OY; if XF then X, Y = XF(X, Y) end; X, Y = floor(X*SS), floor(Y*SS)")
s = swap(s, "if y > 70 then local k = 1-0.34*(y-70)/38;", ("if y > %d then local k = 1-0.34*(y-%d)/%d;"):format(FY0-38*CK, FY0-38*CK, 38*CK))
s = swap(s, "and y<84 then", ("and y<%d then"):format(FY0-24*CK))
run(open(s), "brush")
s = slurp(HERO.."figures.lua")
local a, b = s:find("FIG = {}", 1, true); local c = s:find("function crescent", 1, true); assert(a and c, "figures.lua")
run(open(s:sub(1, b).."\n"..s:sub(c)), "figures")
function tp0(q) return {q[1]*g+ox, q[2]*g+oy} end   -- 돌리기 전 자리
-- 발 기준점 (FX0,FY0) 둘레로 돌리고 옮기기. deg + = 오른쪽 (앞)으로 넘어짐
function topple(deg, dx, dy) local ca, sa = math.cos(math.rad(deg)), math.sin(math.rad(deg))
  return function(x, y) local a, b = x-FX0, y-FY0; return FX0+a*ca-b*sa+dx*CK, FY0+a*sa+b*ca+dy*CK end end
