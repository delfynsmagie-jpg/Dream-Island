#!/usr/bin/env python3
"""pages_essai.py dossier : de toutes petites pages, pour savoir ce que Safari sait afficher sur cette machine."""
import sys
T = """<!doctype html><meta charset="utf-8"><style>html,body{margin:0;position:fixed;inset:0;overflow:hidden;background:#231e41}#canvas{display:block;position:absolute;left:0;top:0}</style>
<canvas id="canvas" width="800" height="400"></canvas><script>const c=document.getElementById('canvas');let n=0;%s</script>"""
GL = """const g=c.getContext('webgl2',%s);function f(){n++;g.clearColor(n%%60<30?0.1:0.9,0.8,0.2,1);g.clear(g.COLOR_BUFFER_BIT);%s requestAnimationFrame(f)}requestAnimationFrame(f);window.dit=()=>n+' images, erreur '+g.getError();"""
TRI = """g.useProgram(p);g.drawArrays(g.TRIANGLES,0,3);"""
PROG = """const s=(t,x)=>{const o=g.createShader(t);g.shaderSource(o,x);g.compileShader(o);return o};const p=g.createProgram();g.attachShader(p,s(g.VERTEX_SHADER,`#version 300 es
void main(){vec2 v=vec2(float(gl_VertexID&1)*2.-1.,float(gl_VertexID>>1)*2.-1.);gl_Position=vec4(v*.7,0.,1.);}`));g.attachShader(p,s(g.FRAGMENT_SHADER,`#version 300 es
precision highp float;out vec4 o;void main(){o=vec4(.9,.2,.3,1.);}`));g.linkProgram(p);"""
d = sys.argv[1]
GODOT = "{alpha:false,depth:true,stencil:false,antialias:false,premultipliedAlpha:true,preserveDrawingBuffer:false,powerPreference:'high-performance'}"
pages = {
	"deux_d": "const x=c.getContext('2d');function f(){n++;x.fillStyle=n%60<30?'#2c5':'#5c2';x.fillRect(0,0,800,400);requestAnimationFrame(f)}requestAnimationFrame(f);window.dit=()=>n+' images';",
	"gl_simple": GL % ("{}", ""),
	"gl_godot": GL % (GODOT, ""),
}
trois = GL % (GODOT, TRI)
i = trois.index(";") + 1
pages["gl_trois"] = trois[:i] + PROG + trois[i:]
for nom, code in pages.items():
	open(f"{d}/essai_{nom}.html", "w", encoding="utf-8").write(T % code)
