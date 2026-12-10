v {xschem version=3.4.8RC file_version=1.2}
G {
Y <= not (not A)  after delay ;}
K {}
V {}
S {}
E {}
B 2 -300 -400 -200 -300 {}
B 2 300 -400 700 -200 {flags=graph
y1=0
y2=2
x1=0
x2=1e-06
node="out
in"
color="4 5"
dataset=-1}
B 2 300 -100 600 200 {flags=graph y1=-1 y2=1 node=VDD color=4}
B 2 800 -400 1200 -200 {flags=graph y1=0 y2=1 node=x color=5}
T {Ctrl-Click to execute launcher} 200 -60 0 0 0.3 0.3 {layer=11}
T {Big title} 0 -300 0 0 1.5 1.5 {}
C {res.sym} 0 0 0 0 {name=R1 value=1k}
C {vdd.sym} 0 -100 0 0 {name=l1 lab=VDD}
C {gnd.sym} 0 100 0 0 {name=l2 lab=GND}
N 0 -30 0 -100 {lab=VDD}
N 0 30 0 100 {lab=GND}
