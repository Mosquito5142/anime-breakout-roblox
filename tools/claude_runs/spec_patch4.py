import re,os
p=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/src/Client/SkillArt.luau'; s=open(p,encoding='utf-8').read()
def fn(name,body):
    global s
    i=s.index("function draw."+name+"("); j=s.index("\nend\n",i)+5; s=s[:i]+body.strip("\n")+"\n"+s[j:]
fn("swap",'''
function draw.swap(p, hi, _, _, core) -- two arrows chasing each other round a spark
	local ready = core == WHITE
	local cyan, mint = ready and CYAN or core, ready and MINT or hi
	p.arc(0.5, 0.5, 0.36, 196, 312, 0.05, 0.13, cyan, 3)
	p.tip(0.89, 0.4, 0.27, 56, cyan, 4)
	p.line(0.74, 0.26, 0.83, 0.33, 0.13, cyan, 4)
	p.arc(0.5, 0.5, 0.36, 16, 132, 0.05, 0.13, mint, 3)
	p.tip(0.11, 0.6, 0.27, 236, mint, 4)
	p.line(0.26, 0.74, 0.17, 0.67, 0.13, mint, 4)
	p.bar(0.5, 0.5, 0.42, 0.06, 0, 0.5, core, 5)
	p.bar(0.5, 0.5, 0.06, 0.42, 0, 0.5, core, 5)
	p.bar(0.5, 0.5, 0.18, 0.18, 45, 0.15, core, 6)
	p.light(0.5, 0.5, 0.09, 0.09, 45, 0.15, cyan, 7)
end''')
fn("room",'''
function draw.room(p, hi, main, dark, core, second) -- a dome with its grid, and the cross that heals inside
	p.light(0.5, 0.5, 0.82, 0.74, 0, 0.5, dark, 2)
	p.light(0.42, 0.4, 0.5, 0.42, -30, 0.5, main:Lerp(dark, 0.45), 3)
	p.arc(0.5, 0.76, 0.41, 180, 360, 0.07, 0.07, hi, 5, 1.6)
	p.arc(0.5, 0.76, 0.17, 180, 360, 0.025, 0.025, main, 4, 3.7)
	p.light(0.5, 0.4, 0.64, 0.028, 0, 0, main, 4)
	p.light(0.5, 0.58, 0.76, 0.028, 0, 0, main, 4)
	p.arc(0.5, 0.78, 0.42, 0, 360, 0.055, 0.055, hi, 6, 0.24)
	p.bar(0.5, 0.52, 0.36, 0.13, 0, 0.2, second, 7)
	p.bar(0.5, 0.52, 0.13, 0.36, 0, 0.2, second, 8)
	p.light(0.5, 0.52, 0.34, 0.12, 0, 0.2, second, 9)
	p.light(0.47, 0.42, 0.04, 0.11, 0, 0.5, core, 10)
	p.light(0.27, 0.3, 0.17, 0.055, -56, 0.5, core, 8)
end''')
fn("sever",'''
function draw.sever(p, hi, main, dark, core, second) -- one stroke, and the dome slides apart in two halves
	for _, s in { -1, 1 } do
		local x, y = 0.5 + s * 0.1, 0.5 + s * 0.1
		p.bar(x, y, 0.62, 0.62, 0, 0.5, s < 0 and main or dark, 2)
		p.light(x - 0.03, y - 0.03, 0.5, 0.5, 0, 0.5, s < 0 and hi or main, 3)
		p.arc(x, y, 0.19, s < 0 and 135 or -45, s < 0 and 315 or 135, 0.03, 0.03, dark, 4) -- what is left of its grid
	end
	p.light(0.27, 0.24, 0.16, 0.06, -45, 0.5, core, 5)
	p.light(0.5, 0.5, 1.02, 0.25, -45, 0.2, INK, 6) -- the gap
	p.light(0.44, 0.56, 0.62, 0.05, -45, 0.5, second, 7)
	p.light(0.56, 0.44, 0.62, 0.05, -45, 0.5, second, 7)
	p.line(0.03, 0.97, 0.97, 0.03, 0.05, core, 8)
	p.light(0.5, 0.5, 0.86, 0.12, -45, 0.5, core, 8)
	for _, q in { { 0.73, 0.1, 0.62, 0.02 }, { 0.92, 0.3, 1, 0.42 }, { 0.27, 0.9, 0.38, 0.98 }, { 0.08, 0.7, 0, 0.58 } } do
		p.line(q[1], q[2], q[3], q[4], 0.045, core, 7)
	end
end''')
fn("fist",'''
function draw.fist(p, hi, main, dark, core) -- coming straight at you
	for i = 0, 4 do -- the blow
		local a = math.rad(-170 + i * 40)
		p.line(0.5 + math.cos(a) * 0.42, 0.52 + math.sin(a) * 0.42, 0.5 + math.cos(a) * 0.5, 0.52 + math.sin(a) * 0.5, 0.06, core, 2)
	end
	p.bar(0.52, 0.84, 0.34, 0.22, 0, 0.2, dark, 2) -- wrist
	p.bar(0.5, 0.52, 0.64, 0.5, 0, 0.3, main, 3)
	for i = 0, 3 do
		p.light(0.265 + i * 0.157, 0.42, 0.135, 0.32, 0, 0.4, hi, 5)
		p.light(0.265 + i * 0.157, 0.33, 0.08, 0.07, 0, 0.5, core, 6)
		if i > 0 then
			p.light(0.186 + i * 0.157, 0.42, 0.03, 0.32, 0, 0, INK, 6)
		end
	end
	p.light(0.44, 0.65, 0.48, 0.19, -8, 0.5, INK, 7)
	p.light(0.43, 0.65, 0.4, 0.12, -8, 0.5, hi, 8) -- thumb
end''')
s=s.replace('local BASE: { [string]: Color3 } = { room = CYAN } --','local BASE: { [string]: Color3 } = { room = CYAN, sever = CYAN } --').replace('sever = CYAN, flame','sever = Color3.fromHex("B99BFF"), flame')
open(p,'w',encoding='utf-8',newline='\n').write(s)
