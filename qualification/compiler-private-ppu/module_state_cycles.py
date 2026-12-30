"""Modules compiled twice in one run must not keep what belonged to their first compilation."""
import os


# One unit of a graph.  K changes with the unit that is edited and goes through
# the inline routine into the implementation CRC of every unit that uses it, so
# that a cycle around the edited unit is compiled more than once.
UNIT = '''unit %(name)s;
{$mode unleashed}
{$modeswitch functionreferences}
{$inline on}
interface
uses SysUtils%(interface_uses)s;
const K%(id)s=%(version)s;
type
  TItem%(id)s=record Name:string; Number:Integer; end;
  TItems%(id)s=array[0..0] of TItem%(id)s;
  TLines%(id)s=class
    Items:^TItems%(id)s;
    Index:Integer;
    function Number(const AIndex:Integer):Integer; inline;
%(ask_declaration)s  end;
%(added_declaration)s%(ancestors)sfunction Total%(id)s:Integer; inline;
function Check%(id)s:Integer;
implementation
%(implementation_uses)s
function TLines%(id)s.Number(const AIndex:Integer):Integer;
begin Result:=Items^[AIndex].Number; end;
%(ask_body)s%(added_body)sfunction Total%(id)s:Integer;
begin Result:=1%(constants)s; end;
function Check%(id)s:Integer;
%(threadstatic)svar Data:array[0..1] of TItem%(id)s;
begin
  Data[1].Number:=0;
%(calls)s  Result:=Data[1].Number+Total%(id)s;
end;
end.
'''

# name: (option, features, interface uses, implementation uses, edited unit,
#        units with the feature, uses clause of the program)
CASES = {
    # A list of the specializations made for a generic, by name: internal error
    # 200602034 or an access violation at the end of the second interface.
    'generic': ('-O2', ('generic',),
                ((), (), ()), ((1, 2), (0,), ()), 2, (0,), (1, 0, 2)),
    # The threadvars declared in routines: an access violation when the list of
    # the threadvars was made.
    'threadstatic': ('-O2', ('threadstatic',),
                     ((), (0,), (1,)), ((1, 2), (), ()), 2, (2,), (2, 1, 0)),
    # A type derived from one local to an inline routine of another unit was put
    # into that unit: internal error 200306067 when it was resolved again.
    'derived': ('-O1', ('lines',),
                ((), (0,), (0,), (0,), (0, 1, 3)), ((2, 3, 4), (2,), (), (1, 2), ()),
                1, (1, 2, 3, 4), (4, 1, 2, 0, 3)),
    # The implementation of a generic's unit uses one that waits to be resolved
    # again, and a specialization looked through its freed definitions.  What
    # these hold depends on the addresses: without that fix alone the case
    # reaches the place, but the compiler ends there only now and then.
    'waiting': ('-O2', ('generic',),
                ((), (0,), (1,)), ((2,), (), ()), 1, (0, 1, 2), (0, 1, 2)),
}


def unit_source(case, number, step):
    _, features, interface_uses, implementation_uses, edited, featured, _ = case
    has = lambda feature, unit: feature in features and unit in featured
    used = interface_uses[number] + implementation_uses[number]
    calls = ''
    for other in used:
        if has('lines', other):
            calls += (f'  var L{other}:=TLines{other}.Create; var D{other}:array[0..1] of TItem{other};\n'
                      f'  L{other}.Items:=@D{other}; L{other}.Index:=1; D{other}[1].Number:=7;\n'
                      f'  if L{other}.Number(L{other}.Index)<>7 then Halt(3); L{other}.Free;\n')
        if has('generic', other):
            calls += (f'  var G{other}:=TLines{other}.Create;\n'
                      f'  if G{other}.Ask<Integer>(nil,3)<>3 then Halt(4); G{other}.Free;\n')
    static = has('threadstatic', number)
    if static:
        calls += '  Inc(Calls); if Calls<>41 then Halt(5);\n'
    version = step if number == edited else 0
    ask = 'Ask<T>(const F:TFunc<T>; const Default:T):T;'
    names = lambda units: ''.join(f',unit{unit}' for unit in units)
    return UNIT % dict(
        id=number, name=f'unit{number}', version=version,
        interface_uses=names(interface_uses[number]),
        implementation_uses='uses '+names(implementation_uses[number])[1:]+';' if implementation_uses[number] else '',
        ask_declaration=f'    function {ask}\n' if has('generic', number) else '',
        ask_body=(f'function TLines{number}.{ask}\nbegin if Assigned(F) then Result:=F() else Result:=Default; end;\n'
                  if has('generic', number) else ''),
        added_declaration=f'function Added{version}:Integer;\n' if version else '',
        added_body=f'function Added{version}:Integer; begin Result:={version}; end;\n' if version else '',
        ancestors=''.join(f'type TOf{number}_{unit}=TLines{unit};\n' for unit in interface_uses[number]),
        constants=''.join(f'+K{unit}' for unit in used),
        threadstatic='threadstatic Calls:Integer=40;\n' if static else '', calls=calls)


def check_module_state_cycles(command, output, run):
    output.mkdir()
    recompiled = set()
    for name, case in CASES.items():
        folder = output / name
        folder.mkdir()
        option, _, interface_uses, implementation_uses, edited, _, order = case
        options = command+[option, '-Fu'+str(folder), '-FU'+str(folder), '-FE'+str(folder)]
        count = len(interface_uses)
        for step in range(4):
            for number in range(count) if step == 0 else (edited,):
                source = folder/f'unit{number}.pas'
                source.write_text(unit_source(case, number, step))
                os.utime(source, (1700000000+4*step, 1700000000+4*step))
            expected = [1+sum(step for unit in interface_uses[number]+implementation_uses[number] if unit == edited)
                        for number in range(count)]
            main = folder/f'main_{step}.dpr'
            main.write_text('program main;\n{$mode delphi}\nuses {$ifdef unix}cthreads,{$endif}'
                            + ','.join(f'unit{unit}' for unit in order) + ';\nbegin\n'
                            + ''.join(f'  if Check{number}<>{value} then Halt({10+number});\n'
                                      for number, value in enumerate(expected))
                            + "  WriteLn('STATE_OK');\nend.\n")
            log = run(options+[str(main)], folder, folder/f'{step}-build.log').lower()
            if any(log.count(f'parsing interface of unit unit{number}\n') >= 2 for number in range(count)):
                recompiled.add(name)
            executable = main.with_suffix('.exe' if os.name == 'nt' else '')
            assert run([str(executable)], folder, folder/f'{step}-run.log').strip() == 'STATE_OK'
    assert recompiled == set(CASES), 'Every graph must compile a unit twice in one run: '+repr(recompiled)
