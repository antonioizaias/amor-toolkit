FNR == 1 { file++ }
{
  key = $2 "|" $3; tables[$2] = 1; label[key] = $4
  if (file == 1) { l[key] = $5; nl[$2]++ } else { a[key] = $5; na[$2]++ }
}
END {
  for (k in l) {
    split(k, p, "|"); t = p[1]
    if (!(k in a)) { only_l[t]++; print "x|" t "|só no local|" label[k] "|" p[2] > details; continue }
    if (l[k] != a[k]) {
      n = split(l[k], cl, ";"); split(a[k], ca, ";"); cols = ""
      delete va; for (i in ca) { split(ca[i], kv, "="); va[kv[1]] = kv[2] }
      for (i = 1; i < n; i++) { split(cl[i], kv, "="); if (va[kv[1]] != kv[2]) cols = cols (cols ? ", " : "") kv[1] }
      if (cols == "") cols = "colunas que só existem em um dos bancos"
      dif[t]++; print "x|" t "|diferente em " cols "|" label[k] "|" p[2] > details
    }
  }
  for (k in a) if (!(k in l)) { split(k, p, "|"); only_a[p[1]]++; print "x|" p[1] "|só na Azure|" label[k] "|" p[2] > details }
  for (t in tables) printf "%-26s %7d %7d %12d %12d %11d%s\n", t, nl[t], na[t], only_l[t], only_a[t], dif[t], (only_l[t] + only_a[t] + dif[t] ? "  <" : "")
}
