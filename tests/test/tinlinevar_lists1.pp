{ the type of a variable that gets a bracket list: integers keep their width,
  literals are of the default string type; lists in a tuple are typed alike }
{$mode unleashed}{$modeswitch unicodestrings}
program tinlinevar_lists1;
uses SysUtils;

var
  Big: Int64 = 5000000000;
  Small: Byte = 3;
  Amount: Currency = 922337203685477.5807;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then begin WriteLn('FAILED: ', What); Halt(1); end;
end;

begin
  var A := [Big];
  Check(A[0] = 5000000000, 'Int64');
  var B := [1, Big];
  Check(B[1] = 5000000000, 'Int64 behind a small number');
  var C := [1, 5000000000];
  Check(C[1] = 5000000000, 'large constant');
  var D := [Small, 300];
  Check((SizeOf(D[0]) = 4) and (D[1] = 300), 'small numbers');
  var E := [Amount];
  Check(E[0] = Amount, 'Currency');
  var F := ['q', 'r'];
  var G := ['ab', 'r'];
  Check((SizeOf(F[0][1]) = SizeOf(Char)) and (SizeOf(G[0][1]) = SizeOf(Char)), 'strings');
  var S: TArray<string> := F;
  Check(S[1] = 'r', 'as TArray<string>');

  var T := (1, [1, 2, 300], ['q', 'r'], ['ab', 'c']);
  var (N, X, Y, Z) := T;
  Check((N = 1) and (X[2] = 300) and (Y[1] = 'r') and (Z[0] = 'ab'), 'lists in a tuple');
  var M := (X: [1, Big], Y: 3);
  Check(M.X[1] = Big, 'list in a named tuple');
  var K: Integer;
  (S, K) := (['a', 'bc'], 7);
  Check((S[1] = 'bc') and (K = 7), 'assigned to several variables');
end.
