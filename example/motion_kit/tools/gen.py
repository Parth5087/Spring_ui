import re
root='/home/claude/motion_kit/'
src=open(root+'tools/premium.src').read()
fns=re.findall(r'^@(fn|fnr) (\w+)\(([^)]*)\)\n(.*?)^@end',src,re.S|re.M)
tg=re.findall(r'^@toggle (\w+) (\w+) ([\d.]+) (.+?)\n(.*?)^@end',src,re.S|re.M)
assert len(tg)==11,len(tg)
js=''; dart=''
for kind,name,args,body in fns:
    a=[x.strip() for x in args.split(',') if x.strip()]
    js+=f"function {name}({','.join(a)}){{\n{body}}}\n"
    typed=', '.join(('int ' if x in('i','kind') else 'num ')+x for x in a)
    if name in('frame','recess'): typed=', '.join('int '+x for x in a)
    if name in('chrome',): typed=', '.join('num '+x for x in a)
    typed=typed.replace('num col','int col').replace('num core','int core')
    dart+=f"  {'double' if kind=='fnr' else 'void'} {name}({typed}) {{\n{body}  }}\n\n"
for cls,key,dur,title,body in tg:
    js+=f"function t_{key}(){{\n{body}}}\n"
    dart+=f"  void t_{key}() {{\n{body}  }}\n\n"
# int return helpers
dart=re.sub(r'return (x \* 4\.6 - 3|y \* 4\.6 \+ 2);',r'return (\1).toDouble();',dart)
dart=dart.replace('return i % 2 == 0 ? 14 + (i % 3 - 1) * 4 : 14.0;','return (i % 2 == 0 ? 14 + (i % 3 - 1) * 4 : 14).toDouble();')
dart=dart.replace('return i % 2 == 0 ? 0 - 14.0 : 0 - 14 + (i % 3 - 1) * 4;','return (i % 2 == 0 ? -14 : -14 + (i % 3 - 1) * 4).toDouble();')
head='''// AA FILE tools/gen.py BANAVE CHE (tools/premium.src mathi). Hathe na badlo.
// ignore_for_file: non_constant_identifier_names, prefer_final_locals
part of 'premium_toggle.dart';

class _Art extends Pen {
'''
open(root+'lib/toggles_premium/art.dart','w').write(head+dart.rstrip()+'\n\n  void draw(String key) {\n    switch (key) {\n'+''.join(f"      case '{k}':\n        t_{k}();\n" for _,k,_,_,_ in tg)+'    }\n  }\n}\n')
widgets=''.join(f'''
/// {title}
class {cls}Toggle extends StatelessWidget {{
  const {cls}Toggle({{super.key, this.value, this.onChanged, this.width = 300}});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: '{key}',
      seconds: {dur},
      name: '{title}',
      value: value,
      onChanged: onChanged,
      width: width);
}}
''' for cls,key,dur,title,_ in tg)
open(root+'lib/toggles_premium/toggles.dart','w').write("// AA FILE tools/gen.py BANAVE CHE.\npart of 'premium_toggle.dart';\n"+widgets)
h=open(root+'tools/shell.html').read()
h=h.replace('/*ART*/',js).replace('/*LIST*/',','.join(f"['{title}','{key}',{dur}]" for _,key,dur,title,_ in tg))
open(root+'preview/toggles.html','w').write(h)
print('ok',len(js.splitlines()))

# ---- video vala toggles, tabs, quantity pickers ----
src=open(root+'tools/classic.src').read()
fns=re.findall(r'^@(fn|fnr) (\w+)\(([^)]*)\)\n(.*?)^@end',src,re.S|re.M)
tg=re.findall(r'^@toggle (\w+) (\w+) ([\d.]+) (.+?)\n(.*?)^@end',src,re.S|re.M)
tabs=re.findall(r'^@tab (\w+) (\w+) (.+?)\n(.*?)^@end',src,re.S|re.M)
picks=re.findall(r'^@pick (\w+) (\w+) (.+?)\n(.*?)^@end',src,re.S|re.M)
assert (len(tg),len(tabs),len(picks))==(8,6,6),(len(tg),len(tabs),len(picks))
js='';dart=''
strp={'s','sub'}; intp={'col','kind','top','bot'}
for kind,name,args,body in fns:
    a=[x.strip() for x in args.split(',') if x.strip()]
    js+=f"function {name}({','.join(a)}){{\n{body}}}\n"
    typed=', '.join(('String ' if x in strp else 'int ' if x in intp else 'num ')+x for x in a)
    dart+=f"  {'int' if kind=='fnr' else 'void'} {name}({typed}) {{\n{body}  }}\n\n"
js+="const join2=(a,b)=>String(a)+b;\n"
dart+="  String join2(num a, String b) => '$a$b';\n\n"
items=[(k,b) for _,k,_,_,b in tg]+[(k,b) for _,k,_,b in tabs]+[(k,b) for _,k,_,b in picks]
for k,b in items:
    js+=f"function d_{k}(){{\n{b}}}\n"
    dart+=f"  void d_{k}() {{\n{b}  }}\n\n"
open(root+'lib/classic/art.dart','w').write("""// AA FILE tools/gen.py BANAVE CHE (tools/classic.src mathi). Hathe na badlo.
// ignore_for_file: non_constant_identifier_names, prefer_final_locals
part of 'classic.dart';

class _Art extends Pen {
"""+dart.rstrip()+'\n\n  void draw(String key) {\n    switch (key) {\n'+''.join(f"      case '{k}':\n        d_{k}();\n" for k,_ in items)+'    }\n  }\n}\n')
w="// AA FILE tools/gen.py BANAVE CHE.\npart of 'classic.dart';\n"
w+="""
class _Frame extends StatelessWidget {
  const _Frame(this.sim, this.size, this.width, this.label);
  final MicroSim sim;
  final Size size;
  final double width;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: width * size.height / size.width,
        child: FittedBox(
            child: MicroCanvas(\n                sim: sim,\n                size: size,\n                drag: sim is _WheelSim || sim is _StockSim,\n                label: label)),
      );
}
"""
def state(cls,fields,sim,body,size,width,label,statefields=''):
    return f"""
class {cls} extends StatefulWidget {{
  const {cls}({{super.key, {fields[0]}, this.width = {width}}});
{fields[1]}  final double width;

  @override
  State<{cls}> createState() => _{cls}State();
}}

class _{cls}State extends State<{cls}> {{
  late final {sim}

  @override
  Widget build(BuildContext context) {{
{body}    return _Frame(_sim, const Size({size}), widget.width, '{label}');
  }}
}}
"""
for cls,key,dur,title,_ in tg:
    init={'daynight':'true','lock':'true'}.get(key,'false')
    w+=state(cls,('this.value, this.onChanged','  final bool? value;\n  final ValueChanged<bool>? onChanged;\n'),
      f"_ToggleSim _sim =\n      _ToggleSim('{key}', {dur}, widget.value ?? {init});",
      """    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
""",'200, 100',200,title)
counts={'underline':(3,0),'pill':(3,0),'elasticTabs':(3,1),'segmented':(3,1),'expanding':(4,1),'iconMorph':(3,1)}
for cls,key,title,_ in tabs:
    n,i=counts[key]
    w+=state(cls,(f'this.initial = {i}, this.onChanged','  final int initial;\n  final ValueChanged<int>? onChanged;\n'),
      f"_TabSim _sim = _TabSim('{key}', {n}, widget.initial);",
      "    _sim.onValue = widget.onChanged;\n",'340, 72',340,title)
pk={'stepper':('_StepperSim',1),'wheel':('_WheelSim',5),'presets':('_PresetSim',1),'entry':('_EntrySim',12),'stock':('_StockSim',3),'unit':('_UnitSim',24)}
for cls,key,title,_ in picks:
    s,i=pk[key]
    w+=state(cls,(f'this.initial = {i}, this.onChanged','  final int initial;\n  final ValueChanged<int>? onChanged;\n'),
      f"{s} _sim = {s}(widget.initial);","    _sim.onValue = widget.onChanged;\n",'200, 170',200,title)
open(root+'lib/classic/widgets.dart','w').write(w)

base=open(root+'tools/shell.html').read()
pen=base[base.index('const dpr='):base.index('/*ART*/')]
h=open(root+'tools/classic_shell.html').read()
def lst(rows): return ','.join(rows)
h=h.replace('/*PEN*/',pen).replace('/*ART*/',js)
h=h.replace('/*TOGGLES*/',lst(f"['{t}','{k}',{d},{'true' if k in ('daynight','lock') else 'false'}]" for _,k,d,t,_ in tg))
h=h.replace('/*TABS*/',lst(f"['{t}','{k}',{counts[k][0]},{counts[k][1]}]" for _,k,t,_ in tabs))
h=h.replace('/*PICKS*/',lst(f"['{t}','{k}',{pk[k][1]}]" for _,k,t,_ in picks))
open(root+'preview/classic.html','w').write(h)
print('classic ok')

# ---- e-commerce ----
src=open(root+'tools/shop.src').read()
fns=re.findall(r'^@(fn|fnr) (\w+)\(([^)]*)\)\n(.*?)^@end',src,re.S|re.M)
shops=re.findall(r'^@shop (\w+) (\w+) ([\d.]+) (\w+)\n(.*?)^@end',src,re.S|re.M)
assert len(shops)==11,len(shops)
js="const join2=(a,b)=>String(a)+b;\n";dart="  double s = 0;\n  String t1 = '', t2 = '', t3 = '';\n  String join2(num a, String b) => '$a$b';\n\n"
for kind,name,args,body in fns:
    pairs=[x.strip().rsplit(' ',1) for x in args.split(',') if x.strip()]
    js+=f"function {name}({','.join(n for _,n in pairs)}){{\n{body}}}\n"
    ret='void' if kind=='fn' else ('int' if name in('ink','soft','face','rim') else 'double')
    dart+=f"  {ret} {name}({', '.join(('List<dynamic>' if t=='List' else t)+' '+n for t,n in pairs)}) {{\n{body}  }}\n\n"
for _,k,_,_,b in shops:
    jb=b.replace('.codeUnitAt(','.charCodeAt(')
    js+=f"function d_{k}(){{\n{jb}}}\n"
    dart+=f"  void d_{k}() {{\n{b}  }}\n\n"
open(root+'lib/shop/art.dart','w').write("// AA FILE tools/gen.py BANAVE CHE (tools/shop.src mathi). Hathe na badlo.\n// ignore_for_file: non_constant_identifier_names, prefer_final_locals\npart of 'shop.dart';\n\nclass _ShopArt extends Pen {\n"+dart.rstrip()+'\n\n  void draw(String key) {\n    switch (key) {\n'+''.join(f"      case '{k}':\n        d_{k}();\n" for _,k,_,_,_ in shops)+'    }\n  }\n}\n')
# widget parameters: (dart type, name, default, art field)
S=lambda n,f,d:('String',n,f"'{d}'",f)
I=lambda n,f,d:('int',n,str(d),f)
params={
 'cart':[S('title','t1','Studio Buds'),S('price','t2','₹1,299')],
 'wishlist':[S('item','t1','Linen overshirt'),I('count','val',128)],
 'checkout':[],'ordermap':[],
 'truck':[S('title','t1','Out for delivery'),S('subtitle','t2','Arriving today')],
 'parcel':[S('subtitle','t1','Left at your door')],
 'tag':[],
 'price':[S('title','t1','Smart Watch S2'),I('oldPrice','old',2499),I('newPrice','val',1999)],
 'coupon':[S('offer','t1','20%'),S('code','t2','SAVE20'),S('saved','t3','You saved ₹240')],
 'pay':[I('amount','val',1299),S('method','t1','UPI')],
 'returns':[I('refund','val',499)],
}
auto={'ordermap','truck','parcel'}
w="// AA FILE tools/gen.py BANAVE CHE.\npart of 'shop.dart';\n"
for cls,key,dur,label,_ in shops:
    ps=params[key]
    extra=', double? this.progress' if False else ''
    ctor=''.join(f"    this.{n} = {d},\n" for _,n,d,_ in ps)
    fields=''.join(f"  final {t} {n};\n" for t,n,_,_ in ps)
    assign=''.join(f"    _sim.a.{f} = widget.{n};\n" for _,n,_,f in ps)
    if key=='ordermap':
        ctor+='    this.progress,\n'; fields+='  final double? progress;\n'; assign+='    _sim.progress = widget.progress;\n'
    if key=='wishlist':
        ctor+='    this.saved = false,\n    this.onChanged,\n'; fields+='  final bool saved;\n  final ValueChanged<bool>? onChanged;\n'; assign+='    _sim.onChanged = widget.onChanged;\n'
        start='widget.saved'
    else:
        ctor+='    this.onDone,\n'; fields+='  final VoidCallback? onDone;\n'; assign+='    _sim.onDone = widget.onDone;\n'
        start='true' if key in auto else 'false'
    w+=f"""
class {cls} extends StatefulWidget {{
  const {cls}({{
    super.key,
{ctor}    this.width = 300,
  }});

{fields}  final double width;

  @override
  State<{cls}> createState() => _{cls}State();
}}

class _{cls}State extends State<{cls}> {{
  late final _ShopSim _sim = _ShopSim('{key}', {dur}, {start});

  @override
  Widget build(BuildContext context) {{
{assign}    return SizedBox(
      width: widget.width,
      height: widget.width * 220 / 300,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(300, 220), label: '{label}'),
      ),
    );
  }}
}}
"""
open(root+'lib/shop/widgets.dart','w').write(w)
base=open(root+'tools/shell.html').read()
pen=base[base.index('const dpr='):base.index('/*ART*/')]
h=open(root+'tools/shop_shell.html').read()
def jsval(d): return d
rows=[]
for cls,key,dur,label,_ in shops:
    vals=','.join(f"{f}:{d}" for _,_,d,f in params[key])
    rows.append(f"['{label}','{key}',{dur},{{{vals}}},{'true' if key in auto else 'false'}]")
open(root+'preview/shop.html','w').write(h.replace('/*PEN*/',pen).replace('/*ART*/',js).replace('/*LIST*/',',\n'.join(rows)))
print('shop ok')

# ---- healthcare loaders ----
src=open(root+'tools/health.src').read()
base_fns=re.findall(r'^@(fn|fnr) (\w+)\(([^)]*)\)\n(.*?)^@end',open(root+'tools/shop.src').read(),re.S|re.M)
base_fns=[f for f in base_fns if f[1] in ('ink','soft','face','rim','pop','card','disc','tick','heart')]
fns=base_fns+re.findall(r'^@(fn|fnr) (\w+)\(([^)]*)\)\n(.*?)^@end',src,re.S|re.M)
fns.append(('fn','knob','num x, num y, num r',"  blur(3); circle(x, y + 3, r, 0x000000, 0.25); blur(0);\n  rg(x - r * 0.35, y - r * 0.4, r * 1.8, [0xffffff, 0xcfccc7], [1, 1], [0, 1]); circle(x, y, r, -1, 1);\n"))
loads=re.findall(r'^@load (\w+) (\w+) (\w+)\n(.*?)^@end',src,re.S|re.M)
assert len(loads)==10,len(loads)
js="";dart="  String t1 = '', t2 = '', t3 = '';\n\n"
for kind,name,args,body in fns:
    pairs=[x.strip().rsplit(' ',1) for x in args.split(',') if x.strip()]
    js+=f"function {name}({','.join(n for _,n in pairs)}){{\n{body}}}\n"
    ret='void' if kind=='fn' else ('int' if name in('ink','soft','face','rim') else 'double')
    dart+=f"  {ret} {name}({', '.join(t+' '+n for t,n in pairs)}) {{\n{body}  }}\n\n"
for _,k,_,b in loads:
    js+=f"function d_{k}(){{\n{b}}}\n"
    dart+=f"  void d_{k}() {{\n{b}  }}\n\n"
open(root+'lib/health/art.dart','w').write("// AA FILE tools/gen.py BANAVE CHE (tools/health.src mathi). Hathe na badlo.\n// ignore_for_file: non_constant_identifier_names, prefer_final_locals\npart of 'health.dart';\n\nclass _HealthArt extends Pen {\n"+dart.rstrip()+'\n\n  void draw(String key) {\n    switch (key) {\n'+''.join(f"      case '{k}':\n        d_{k}();\n" for _,k,_,_ in loads)+'    }\n  }\n}\n')
S=lambda n,f,d:('String',n,f"'{d}'",f)
params={
 'heart':[('int','bpm','72','val'),S('message','t3','Checking your vitals...')],
 'pills':[S('message','t3','Preparing your medicines...')],
 'dna':[S('message','t3','Analysing your sample...')],
 'syringe':[S('message','t3','Getting your dose ready...')],
 'thermo':[S('reading','t1','98.6°'),S('message','t3','Taking your temperature...')],
 'doctor':[S('name','t1','Dr. Mehta'),S('speciality','t2','General physician'),S('message','t3','Connecting you...')],
 'centrifuge':[S('message','t3','Running your tests...')],
 'cross':[S('message','t3','Loading your records...')],
 'breathe':[S('message','t3','')],
 'watch':[S('message','t3','Counting your steps...')],
}
prog={'syringe','thermo','breathe','watch'}
w="// AA FILE tools/gen.py BANAVE CHE.\npart of 'health.dart';\n"
for cls,key,label,_ in loads:
    ps=params[key]
    ctor=''.join(f"    this.{n} = {d},\n" for _,n,d,_ in ps)
    fields=''.join(f"  final {t} {n};\n" for t,n,_,_ in ps)
    assign=''.join(f"    _sim.a.{f} = widget.{n};\n" for _,n,_,f in ps)
    if key in prog:
        ctor+='    this.progress,\n'; fields+='  final double? progress;\n'; assign+='    _sim.progress = widget.progress;\n'
    w+=f"""
class {cls} extends StatefulWidget {{
  const {cls}({{
    super.key,
{ctor}    this.width = 240,
  }});

{fields}  final double width;

  @override
  State<{cls}> createState() => _{cls}State();
}}

class _{cls}State extends State<{cls}> {{
  final _sim = _HealthSim('{key}');

  @override
  Widget build(BuildContext context) {{
{assign}    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: '{label}'),
      ),
    );
  }}
}}
"""
open(root+'lib/health/widgets.dart','w').write(w)
base=open(root+'tools/shell.html').read()
pen=base[base.index('const dpr='):base.index('/*ART*/')]
sh=open(root+'tools/shop_shell.html').read()
helpers=sh[sh.index("let s=0,"):sh.index('/*ART*/')]
h=open(root+'tools/health_shell.html').read()
rows=[]
for cls,key,label,_ in loads:
    vals=','.join(f"{f}:{d}" for _,_,d,f in params[key])
    rows.append(f"['{label}','{key}',{{{vals}}}]")
open(root+'preview/health.html','w').write(h.replace('/*PEN*/',pen+helpers).replace('/*ART*/',js).replace('/*LIST*/',',\n'.join(rows)))
print('health ok')

# ---- ratings ----
src=open(root+'tools/rating.src').read()
fns=re.findall(r'^@(fn|fnr) (\w+)\(([^)]*)\)\n(.*?)^@end',src,re.S|re.M)
rates=re.findall(r'^@rate (\w+) (\w+)\n(.*?)^@end',src,re.S|re.M)
assert len(rates)==6,len(rates)
js="const join2=(a,b)=>String(a)+b;\n"
dart="  double s = 0;\n  String t1 = '';\n  List<String> tags = const [];\n  final hits = List<double>.filled(9, 0);\n  String join2(Object a, Object b) => '$a$b';\n\n"
ints={'ink','soft','chipCol','scoreCol','textCol'}
for kind,name,args,body in fns:
    pairs=[x.strip().rsplit(' ',1) for x in args.split(',') if x.strip()]
    js+=f"function {name}({','.join(n for _,n in pairs)}){{\n{body}}}\n"
    ret='void' if kind=='fn' else ('int' if name in ints else 'double')
    dart+=f"  {ret} {name}({', '.join(t+' '+n for t,n in pairs)}) {{\n{body}  }}\n\n"
for _,k,b in rates:
    js+=f"function d_{k}(){{\n{b}}}\n"
    dart+=f"  void d_{k}() {{\n{b}  }}\n\n"
open(root+'lib/rating/art.dart','w').write("// AA FILE tools/gen.py BANAVE CHE (tools/rating.src mathi). Hathe na badlo.\n// ignore_for_file: non_constant_identifier_names, prefer_final_locals\npart of 'rating.dart';\n\nclass _RateArt extends Pen {\n"+dart.rstrip()+'\n\n  void draw(String key) {\n    switch (key) {\n'+''.join(f"      case '{k}':\n        d_{k}();\n" for _,k,_ in rates)+'    }\n  }\n}\n')
# key: start value, label, extra params (dart type, name, default, assign)
cfg={
 'bounce':(0,'Star rating',[]),
 'scorepill':(-1,'Score 0 to 10',[]),
 'gauge':(10,'Mood gauge',[]),
 'fly':(0,'Rate product',[('String','product',"'Ceramic Mug'",'_sim.a.t1 = widget.product;'),('double','average','4.2','_sim.a.old = (widget.average * 10).round();'),('int','count','128','_sim.a.hit = widget.count;')]),
 'tags':(0,'Rating with tags',[('String','question',"'What went well?'",'_sim.a.t1 = widget.question;'),('List<String>','tags',"const ['Fast', 'Friendly', 'Clean', 'Tasty']",'_sim.a.tags = widget.tags.take(8).toList();')]),
 'scorewheel':(9,'Score wheel',[]),
}
w="""// AA FILE tools/gen.py BANAVE CHE.
part of 'rating.dart';
"""
for cls,key,_ in rates:
    start,label,ps=cfg[key]
    ctor=f"    this.initial = {start},\n    this.onChanged,\n"+''.join(f"    this.{n} = {d},\n" for _,n,d,_ in ps)
    fields="  final int initial;\n  final ValueChanged<int>? onChanged;\n"+''.join(f"  final {t} {n};\n" for t,n,_,_ in ps)
    assign="    _sim.onValue = widget.onChanged;\n"+''.join(f"    {x}\n" for _,_,_,x in ps)
    if key=='tags':
        ctor+='    this.onTags,\n'; fields+='  final ValueChanged<List<String>>? onTags;\n'; assign+='    _sim.onTags = widget.onTags;\n'
    drag='true' if key in('gauge','scorewheel') else 'false'
    w+=f"""
class {cls} extends StatefulWidget {{
  const {cls}({{
    super.key,
{ctor}    this.width = 240,
  }});

{fields}  final double width;

  @override
  State<{cls}> createState() => _{cls}State();
}}

class _{cls}State extends State<{cls}> {{
  late final _RateSim _sim = _RateSim('{key}', widget.initial);

  @override
  Widget build(BuildContext context) {{
{assign}    return SizedBox(
      width: widget.width,
      height: widget.width * 150 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim,
            size: const Size(240, 150),
            drag: {drag},
            label: '{label}'),
      ),
    );
  }}
}}
"""
open(root+'lib/rating/widgets.dart','w').write(w)
base=open(root+'tools/shell.html').read()
pen=base[base.index('const dpr='):base.index('/*ART*/')]
sh=open(root+'tools/shop_shell.html').read()
helpers=sh[sh.index("let s=0,"):sh.index('/*ART*/')]
h=open(root+'tools/rating_shell.html').read()
rows=','.join(f"['{cls}','{key}',{cfg[key][0]}]" for cls,key,_ in rates)
open(root+'preview/rating.html','w').write(h.replace('/*PEN*/',pen+helpers).replace('/*ART*/',js).replace('/*LIST*/',rows))
print('rating ok')
