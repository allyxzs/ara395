Module: ara395
Synopsis: ARA 395 - mecanica celeste: Kepler, vis-viva, Hohmann,
          pontos de Lagrange e n-corpos (leapfrog / figura-8).
          Relogio astronomico de torre: aneis dourados sobre azul-noite.

// ------------------------------------------------------------------
// Constantes fisicas (km, s, km3/s2)
// ------------------------------------------------------------------
define constant $pi :: <double-float> = 3.141592653589793d0;
define constant $mu-sol :: <double-float> = 1.32712440018d11;
define constant $mu-terra :: <double-float> = 398600.4418d0;
define constant $ua-km :: <double-float> = 149597870.7d0;
// razao de massa Terra / (Sol + Terra)
define constant $mu-razao :: <double-float> = 3.0034896d-6;

// ------------------------------------------------------------------
// Formatacao (format-out nao tem %.6f; formatamos a mao, deterministico)
// ------------------------------------------------------------------
define function cat (#rest partes) => (s :: <string>)
  apply(concatenate, partes)
end function cat;

define function linha (s :: <string>) => ()
  format-out("%s\n", s);
end function linha;

define function fmt (x :: <double-float>, casas :: <integer>)
 => (s :: <string>)
  let sinal = if (x < 0.0d0) "-" else "" end;
  let pot :: <integer> = 1;
  for (i from 0 below casas) pot := pot * 10 end for;
  let total :: <integer> =
    floor(abs(x) * as(<double-float>, pot) + 0.5d0);
  let inteiro :: <integer> = floor/(total, pot);
  let resto :: <integer> = modulo(total, pot);
  if (casas = 0)
    cat(sinal, integer-to-string(inteiro))
  else
    let frac = integer-to-string(resto);
    while (size(frac) < casas)
      frac := cat("0", frac);
    end while;
    cat(sinal, integer-to-string(inteiro), ".", frac)
  end if
end function fmt;

define function f0 (x :: <double-float>) => (s :: <string>) fmt(x, 0) end;
define function f1 (x :: <double-float>) => (s :: <string>) fmt(x, 1) end;
define function f2 (x :: <double-float>) => (s :: <string>) fmt(x, 2) end;
define function f3 (x :: <double-float>) => (s :: <string>) fmt(x, 3) end;
define function f6 (x :: <double-float>) => (s :: <string>) fmt(x, 6) end;

// Parse de numero decimal simples ("1.524", "5", "-0.5"); ok = #f se invalido.
define function parse-numero (s :: <string>)
 => (v :: <double-float>, ok :: <boolean>)
  let n = size(s);
  let i = 0;
  let sinal = 1.0d0;
  let valor = 0.0d0;
  let digitos = 0;
  // & nao e curto-circuito em Dylan: guardas de indice sao explicitas.
  if (n > 0)
    if (s[0] = '-')
      sinal := -1.0d0;
      i := 1;
    end if;
  end if;
  let continuar = #t;
  while (continuar)
    if (i < n)
      if (s[i] >= '0' & s[i] <= '9')
        valor := valor * 10.0d0
          + as(<double-float>, as(<integer>, s[i])
               - as(<integer>, '0'));
        digitos := digitos + 1;
        i := i + 1;
      else
        continuar := #f;
      end if;
    else
      continuar := #f;
    end if;
  end while;
  let tem-ponto = #f;
  if (i < n)
    if (s[i] = '.' | s[i] = ',')
      tem-ponto := #t;
    end if;
  end if;
  if (tem-ponto)
    i := i + 1;
    let escala = 0.1d0;
    continuar := #t;
    while (continuar)
      if (i < n)
        if (s[i] >= '0' & s[i] <= '9')
          valor := valor + escala
            * as(<double-float>, as(<integer>, s[i])
                 - as(<integer>, '0'));
          escala := escala * 0.1d0;
          digitos := digitos + 1;
          i := i + 1;
        else
          continuar := #f;
        end if;
      else
        continuar := #f;
      end if;
    end while;
  end if;
  values(sinal * valor, digitos > 0 & i = n)
end function parse-numero;

// ------------------------------------------------------------------
// Nucleo: Kepler, vis-viva, Hohmann
// ------------------------------------------------------------------
// Periodo orbital (dias) para semieixo a em UA em torno do Sol.
define function periodo-dias (a-ua :: <double-float>)
 => (t :: <double-float>)
  let a = a-ua * $ua-km;
  2.0d0 * $pi * sqrt(a * a * a / $mu-sol) / 86400.0d0
end function periodo-dias;

// Periodo (horas) de orbita circular de raio r km em torno da Terra.
define function periodo-horas-terra (r :: <double-float>)
 => (t :: <double-float>)
  2.0d0 * $pi * sqrt(r * r * r / $mu-terra) / 3600.0d0
end function periodo-horas-terra;

define function v-circular (mu :: <double-float>, r :: <double-float>)
 => (v :: <double-float>)
  sqrt(mu / r)
end function v-circular;

define function v-escape (mu :: <double-float>, r :: <double-float>)
 => (v :: <double-float>)
  sqrt(2.0d0 * mu / r)
end function v-escape;

// vis-viva: v = sqrt(mu * (2/r - 1/a))
define function vis-viva (mu :: <double-float>, r :: <double-float>,
                          a :: <double-float>)
 => (v :: <double-float>)
  sqrt(mu * (2.0d0 / r - 1.0d0 / a))
end function vis-viva;

// Equacao de Kepler M = E - e*sin(E), Newton a partir de E = M.
define function kepler-e (e :: <double-float>, m :: <double-float>)
 => (anomalia :: <double-float>)
  let anomalia = m;
  for (i from 0 below 50)
    anomalia := anomalia
      - (anomalia - e * sin(anomalia) - m) / (1.0d0 - e * cos(anomalia));
  end for;
  anomalia
end function kepler-e;

define function anomalia-verdadeira (e :: <double-float>,
                                     anomalia-e :: <double-float>)
 => (nu :: <double-float>)
  2.0d0 * atan2(sqrt(1.0d0 + e) * sin(anomalia-e / 2.0d0),
                sqrt(1.0d0 - e) * cos(anomalia-e / 2.0d0))
end function anomalia-verdadeira;

// Transferencia de Hohmann entre orbitas circulares r1 -> r2 (mesma mu).
// Devolve dv1, dv2, dv total, tempo de transferencia (s) e semieixo at.
define function hohmann (mu :: <double-float>, r1 :: <double-float>,
                         r2 :: <double-float>)
 => (dv1 :: <double-float>, dv2 :: <double-float>,
     total :: <double-float>, tempo :: <double-float>,
     at :: <double-float>)
  let at = (r1 + r2) / 2.0d0;
  let dv1 = vis-viva(mu, r1, at) - v-circular(mu, r1);
  let dv2 = v-circular(mu, r2) - vis-viva(mu, r2, at);
  let tempo = $pi * sqrt(at * at * at / mu);
  values(dv1, dv2, dv1 + dv2, tempo, at)
end function hohmann;

// Periodo sinodico (dias) entre dois periodos orbitais em dias.
define function periodo-sinodico (t1 :: <double-float>,
                                  t2 :: <double-float>)
 => (t :: <double-float>)
  1.0d0 / abs(1.0d0 / t1 - 1.0d0 / t2)
end function periodo-sinodico;

// ------------------------------------------------------------------
// Pontos de Lagrange (problema restrito circular, unidades adimensionais:
// distancia Sol-Terra = 1, massas 1-mu e mu, referencial girante)
// ------------------------------------------------------------------
define function f-lagrange (mu :: <double-float>, x :: <double-float>)
 => (f :: <double-float>)
  let d1 = x + mu;
  let d2 = x - 1.0d0 + mu;
  x - (1.0d0 - mu) * d1 / (abs(d1) * abs(d1) * abs(d1))
    - mu * d2 / (abs(d2) * abs(d2) * abs(d2))
end function f-lagrange;

// Newton com derivada numerica para os pontos colineares L1, L2, L3.
define function lagrange-x (mu :: <double-float>, chute :: <double-float>)
 => (x :: <double-float>)
  let x = chute;
  for (i from 0 below 100)
    let h = 1.0d-7;
    let derivada = (f-lagrange(mu, x + h) - f-lagrange(mu, x - h))
      / (2.0d0 * h);
    x := x - f-lagrange(mu, x) / derivada;
  end for;
  x
end function lagrange-x;

// Esfera de influencia da Terra: a * mu^(2/5), em km.
define function esfera-influencia () => (r :: <double-float>)
  $ua-km * exp(0.4d0 * log($mu-razao))
end function esfera-influencia;

// Raio de Hill da Terra: a * (mu/3)^(1/3), em km.
define function raio-hill () => (r :: <double-float>)
  $ua-km * exp(log($mu-razao / 3.0d0) / 3.0d0)
end function raio-hill;

// ------------------------------------------------------------------
// n-corpos: leapfrog (kick-drift-kick, simpletico) e figura-8
// ------------------------------------------------------------------
// pos/vel planos de tamanho 6: [x1 y1 x2 y2 x3 y3], G = 1, massas = 1.
define function aceleracoes (pos :: <vector>, acc :: <vector>) => ()
  for (i from 0 below 3)
    acc[2 * i] := 0.0d0;
    acc[2 * i + 1] := 0.0d0;
  end for;
  for (i from 0 below 3)
    for (j from 0 below 3)
      if (i ~= j)
        let dx = pos[2 * j] - pos[2 * i];
        let dy = pos[2 * j + 1] - pos[2 * i + 1];
        let r2 = dx * dx + dy * dy;
        let inv-r3 = 1.0d0 / (r2 * sqrt(r2));
        acc[2 * i] := acc[2 * i] + dx * inv-r3;
        acc[2 * i + 1] := acc[2 * i + 1] + dy * inv-r3;
      end if;
    end for;
  end for;
end function aceleracoes;

define function energia-3 (pos :: <vector>, vel :: <vector>)
 => (e :: <double-float>)
  let cinetica = 0.0d0;
  for (i from 0 below 6)
    cinetica := cinetica + 0.5d0 * vel[i] * vel[i];
  end for;
  let potencial = 0.0d0;
  for (i from 0 below 3)
    for (j from i + 1 below 3)
      let dx = pos[2 * j] - pos[2 * i];
      let dy = pos[2 * j + 1] - pos[2 * i + 1];
      potencial := potencial - 1.0d0 / sqrt(dx * dx + dy * dy);
    end for;
  end for;
  cinetica + potencial
end function energia-3;

// Figura-8 de Chenciner-Montgomery: tres massas iguais perseguindo-se
// na mesma curva em forma de oito, periodo T ~ 6.3259 (G = m = 1).
define function figura8 (passos :: <integer>, dt :: <double-float>)
 => (e0 :: <double-float>, e1 :: <double-float>,
     retorno :: <double-float>)
  let pos = make(<vector>, size: 6, fill: 0.0d0);
  let vel = make(<vector>, size: 6, fill: 0.0d0);
  let acc = make(<vector>, size: 6, fill: 0.0d0);
  pos[0] := 0.97000436d0;  pos[1] := -0.24308753d0;
  pos[2] := -0.97000436d0; pos[3] := 0.24308753d0;
  pos[4] := 0.0d0;         pos[5] := 0.0d0;
  vel[0] := 0.466203685d0;  vel[1] := 0.43236573d0;
  vel[2] := 0.466203685d0;  vel[3] := 0.43236573d0;
  vel[4] := -0.93240737d0;  vel[5] := -0.86473146d0;
  let x0 = pos[0];
  let y0 = pos[1];
  let e0 = energia-3(pos, vel);
  for (passo from 0 below passos)
    aceleracoes(pos, acc);
    for (i from 0 below 6)
      vel[i] := vel[i] + 0.5d0 * dt * acc[i];
      pos[i] := pos[i] + dt * vel[i];
    end for;
    aceleracoes(pos, acc);
    for (i from 0 below 6)
      vel[i] := vel[i] + 0.5d0 * dt * acc[i];
    end for;
  end for;
  let dx = pos[0] - x0;
  let dy = pos[1] - y0;
  values(e0, energia-3(pos, vel), sqrt(dx * dx + dy * dy))
end function figura8;

// Orbita circular de dois corpos (mu = 1, r = 1, v = 1): leapfrog
// conserva a energia; Euler explicito espirala para fora.
define function dois-corpos (leapfrog? :: <boolean>,
                             passos :: <integer>, dt :: <double-float>)
 => (e0 :: <double-float>, e1 :: <double-float>,
     r-final :: <double-float>, desvio-max :: <double-float>)
  let x = 1.0d0;
  let y = 0.0d0;
  let vx = 0.0d0;
  let vy = 1.0d0;
  let e0 = -0.5d0;
  let desvio = 0.0d0;
  for (passo from 0 below passos)
    if (leapfrog?)
      let r = sqrt(x * x + y * y);
      let inv-r3 = 1.0d0 / (r * r * r);
      vx := vx - 0.5d0 * dt * x * inv-r3;
      vy := vy - 0.5d0 * dt * y * inv-r3;
      x := x + dt * vx;
      y := y + dt * vy;
      r := sqrt(x * x + y * y);
      inv-r3 := 1.0d0 / (r * r * r);
      vx := vx - 0.5d0 * dt * x * inv-r3;
      vy := vy - 0.5d0 * dt * y * inv-r3;
    else
      let r = sqrt(x * x + y * y);
      let inv-r3 = 1.0d0 / (r * r * r);
      let ax = -x * inv-r3;
      let ay = -y * inv-r3;
      x := x + dt * vx;
      y := y + dt * vy;
      vx := vx + dt * ax;
      vy := vy + dt * ay;
    end if;
    let r-agora = sqrt(x * x + y * y);
    let energia = 0.5d0 * (vx * vx + vy * vy) - 1.0d0 / r-agora;
    if (abs(energia - e0) > desvio)
      desvio := abs(energia - e0);
    end if;
  end for;
  let r-final = sqrt(x * x + y * y);
  values(e0, 0.5d0 * (vx * vx + vy * vy) - 1.0d0 / r-final,
         r-final, desvio)
end function dois-corpos;

// ------------------------------------------------------------------
// Secoes impressas (demo e comandos individuais)
// ------------------------------------------------------------------
define constant $planetas = #["Mercúrio", "Vênus", "Terra", "Marte",
                              "Júpiter", "Saturno", "Urano", "Netuno"];
define constant $semieixos = #[0.387d0, 0.723d0, 1.0d0, 1.524d0,
                               5.203d0, 9.537d0, 19.19d0, 30.07d0];

define function secao-planetas () => ()
  linha("Anel I — Terceira lei de Kepler: T = 2*pi*sqrt(a^3/mu)");
  for (i from 0 below size($planetas))
    let a = $semieixos[i];
    let t = periodo-dias(a);
    linha(cat("  ", $planetas[i], ": a=", f3(a), " UA  T=",
              f1(t), " dias (", f3(t / periodo-dias(1.0d0)), " anos)"));
  end for;
  linha(cat("  Terra: T=", f3(periodo-dias(1.0d0)),
            " dias; sinódico Terra-Marte=",
            f1(periodo-sinodico(periodo-dias(1.0d0),
                                periodo-dias(1.524d0))), " dias"));
end function secao-planetas;

define function secao-kepler () => ()
  linha("Anel II — Equação de Kepler M = E - e*sin(E) (Newton)");
  let e1 = kepler-e(0.5d0, 1.0d0);
  linha(cat("  e=0.5, M=1: E=", f6(e1), " rad, anomalia verdadeira=",
            f1(anomalia-verdadeira(0.5d0, e1) * 180.0d0 / $pi),
            " graus"));
  let e2 = kepler-e(0.0167d0, 1.0d0);
  linha(cat("  Terra e=0.0167, M=1: E=", f6(e2),
            " rad; periélio=", f1(vis-viva($mu-sol,
              $ua-km * 0.9833d0, $ua-km)),
            " km/s, afélio=", f1(vis-viva($mu-sol,
              $ua-km * 1.0167d0, $ua-km)), " km/s"));
  let e3 = kepler-e(0.9d0, 0.5d0);
  linha(cat("  e=0.9, M=0.5: E=", f6(e3),
            " rad (cometa bem excêntrico, Newton ainda converge)"));
end function secao-kepler;

define function secao-visviva () => ()
  linha("Anel III — Vis-viva v = sqrt(mu*(2/r - 1/a)) em torno da Terra");
  linha(cat("  LEO r=6778 km (400 km de altitude): v=",
            f3(v-circular($mu-terra, 6778.0d0)), " km/s, T=",
            f2(periodo-horas-terra(6778.0d0)), " h, escape=",
            f3(v-escape($mu-terra, 6778.0d0)), " km/s"));
  linha(cat("  GEO r=42164 km: v=",
            f3(v-circular($mu-terra, 42164.0d0)), " km/s, T=",
            f2(periodo-horas-terra(42164.0d0)),
            " h (dia sideral: fica sobre o mesmo meridiano)"));
  linha(cat("  Lua r=384400 km: v=",
            f3(v-circular($mu-terra, 384400.0d0)), " km/s, T=",
            f1(periodo-horas-terra(384400.0d0) / 24.0d0), " dias"));
  linha(cat("  1 UA do Sol: v circular=",
            f3(v-circular($mu-sol, $ua-km)), " km/s"));
end function secao-visviva;

define function secao-hohmann () => ()
  linha("Anel IV — Transferência de Hohmann (dois impulsos)");
  let (dv1, dv2, total, tempo, at) =
    hohmann($mu-terra, 6778.0d0, 42164.0d0);
  linha(cat("  LEO -> GEO: elipse de transferência a=", f0(at), " km"));
  linha(cat("    dv1=", f3(dv1), " km/s, dv2=", f3(dv2),
            " km/s, total=", f3(total), " km/s, viagem=",
            f2(tempo / 3600.0d0), " h"));
  let (mdv1, mdv2, mtotal, mtempo, mat) =
    hohmann($mu-sol, $ua-km, 1.524d0 * $ua-km);
  linha(cat("  Terra -> Marte: a=", f3(mat / $ua-km), " UA, dv1=",
            f3(mdv1), ", dv2=", f3(mdv2), ", total=", f3(mtotal),
            " km/s"));
  linha(cat("    viagem=", f1(mtempo / 86400.0d0),
            " dias (janela a cada ",
            f1(periodo-sinodico(periodo-dias(1.0d0),
                                periodo-dias(1.524d0))), " dias)"));
end function secao-hohmann;

define function secao-lagrange () => ()
  linha("Anel V — Pontos de Lagrange Sol-Terra (referencial girante)");
  let x1 = lagrange-x($mu-razao, 0.99d0);
  let x2 = lagrange-x($mu-razao, 1.01d0);
  let x3 = lagrange-x($mu-razao, -1.0d0);
  let terra-x = 1.0d0 - $mu-razao;
  linha(cat("  L1 x=", f6(x1), ": ", f0(abs(x1 - terra-x) * $ua-km),
            " km da Terra, rumo ao Sol (SOHO mora lá)"));
  linha(cat("  L2 x=", f6(x2), ": ", f0(abs(x2 - terra-x) * $ua-km),
            " km da Terra, lado oposto (JWST mora lá)"));
  linha(cat("  L3 x=", f6(x3), ": atrás do Sol, a ",
            f3(abs(x3 - terra-x)), " UA da Terra"));
  linha(cat("  L4/L5: (", f3(0.5d0 - $mu-razao), ", +/-",
            f3(sqrt(3.0d0) / 2.0d0),
            ") triângulos equiláteros; estáveis pois mu=",
            f6($mu-razao), " < 0.038521 (Routh)"));
  linha(cat("  Raio de Hill=", f0(raio-hill()),
            " km; esfera de influência=", f0(esfera-influencia()),
            " km"));
end function secao-lagrange;

define function secao-ncorpos () => ()
  linha("Anel VI — n-corpos: leapfrog simplético conserva a energia");
  let (e0, e1, r-final, desvio) = dois-corpos(#t, 20000, 0.005d0);
  linha(cat("  2 corpos, 20000 passos: E0=", f6(e0), ", desvio max=",
            f6(desvio), ", r final=", f6(r-final)));
  let (ee0, ee1, er, edesvio) = dois-corpos(#f, 20000, 0.005d0);
  linha(cat("  Euler explícito, mesmos passos: E final=", f6(ee1),
            ", r final=", f3(er), " (espirala para fora)"));
  let (f0e, f1e, retorno) = figura8(6326, 0.001d0);
  linha(cat("  Figura-8 (3 massas iguais, T~6.326): E0=", f6(f0e),
            ", E final=", f6(f1e)));
  linha(cat("    após um período, distância ao ponto de partida=",
            f6(retorno), " (a coreografia se repete)"));
end function secao-ncorpos;

define function demo () => ()
  linha("ARA 395 — Mecânica celeste em Dylan");
  linha("O céu, em engrenagens");
  linha("Relógio astronômico: seis anéis, do período de Kepler ao caos");
  linha("domado dos três corpos. Constantes: mu_Sol=1.32712440018e11,");
  linha("mu_Terra=398600.4418 km3/s2, 1 UA=149597870.7 km.");
  linha("");
  secao-planetas();
  linha("");
  secao-kepler();
  linha("");
  secao-visviva();
  linha("");
  secao-hohmann();
  linha("");
  secao-lagrange();
  linha("");
  secao-ncorpos();
  linha("");
  linha("O ponteiro fecha o círculo: período, energia e geometria");
  linha("concordam — o relógio da torre marca a hora certa.");
end function demo;

// ------------------------------------------------------------------
// Grafico SVG (gerado pelo nucleo; assets/grafico.svg byte-identico)
// ------------------------------------------------------------------
define function grafico-svg () => (s :: <string>)
  let (dv1, dv2, total, tempo, at) =
    hohmann($mu-terra, 6778.0d0, 42164.0d0);
  let escala = 185.0d0 / 42164.0d0;
  let r-leo = 6778.0d0 * escala;
  let r-geo = 185.0d0;
  let a-px = at * escala;
  let c-px = (42164.0d0 - 6778.0d0) / 2.0d0 * escala;
  let b-px = sqrt(a-px * a-px - c-px * c-px);
  let cx = 410.0d0;
  let cy = 238.0d0;
  let pontos = "";
  for (i from 0 to 60)
    let ang = $pi * as(<double-float>, i) / 60.0d0;
    let x = cx - c-px + a-px * cos(ang);
    let y = cy - b-px * sin(ang);
    pontos := cat(pontos, if (i = 0) "" else " " end,
                  f1(x), ",", f1(y));
  end for;
  let estrelas = "";
  for (i from 0 below 40)
    let ex = 40.0d0 + as(<double-float>, modulo(i * 197, 740));
    let ey = 36.0d0 + as(<double-float>, modulo(i * 89, 388));
    estrelas := cat(estrelas, "<circle cx=\"", f0(ex), "\" cy=\"",
                    f0(ey), "\" r=\"1.6\" fill=\"#e8dcc0\"/>");
  end for;
  cat("<?xml version=\"1.0\" encoding=\"UTF-8\"?>",
    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"820\" height=\"460\" viewBox=\"0 0 820 460\">",
    "<rect width=\"820\" height=\"460\" fill=\"#0d1b2e\"/>",
    estrelas,
    "<rect x=\"16\" y=\"16\" width=\"788\" height=\"428\" fill=\"none\" stroke=\"#c9a227\" stroke-width=\"2\"/>",
    "<circle cx=\"410\" cy=\"238\" r=\"205\" fill=\"none\" stroke=\"#c9a227\" stroke-width=\"1\"/>",
    "<text x=\"410\" y=\"52\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"25\" fill=\"#e8dcc0\">Transferência de Hohmann: LEO para GEO</text>",
    "<text x=\"410\" y=\"76\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"14\" fill=\"#b8a888\">dv1=", f3(dv1), " km/s · dv2=", f3(dv2),
    " km/s · total=", f3(total), " km/s · viagem=", f2(tempo / 3600.0d0), " h</text>",
    "<circle cx=\"410\" cy=\"238\" r=\"", f1(r-geo),
    "\" fill=\"none\" stroke=\"#c9a227\" stroke-width=\"2\"/>",
    "<circle cx=\"410\" cy=\"238\" r=\"", f1(r-leo),
    "\" fill=\"none\" stroke=\"#7fa3c8\" stroke-width=\"2\"/>",
    "<polyline points=\"", pontos,
    "\" fill=\"none\" stroke=\"#e8dcc0\" stroke-width=\"2\"/>",
    "<circle cx=\"410\" cy=\"238\" r=\"14\" fill=\"#1d4e79\" stroke=\"#c9a227\" stroke-width=\"2\"/>",
    "<circle cx=\"", f1(cx + r-leo), "\" cy=\"238\" r=\"4\" fill=\"#e8dcc0\"/>",
    "<circle cx=\"", f1(cx - r-geo), "\" cy=\"238\" r=\"4\" fill=\"#c9a227\"/>",
    "<text x=\"410\" y=\"242\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"11\" fill=\"#e8dcc0\">Terra</text>",
    "<text x=\"", f1(cx + r-leo + 10.0d0),
    "\" y=\"230\" font-family=\"Georgia,serif\" font-size=\"13\" fill=\"#7fa3c8\">LEO 6778 km</text>",
    "<text x=\"", f1(cx - r-geo - 6.0d0),
    "\" y=\"222\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"13\" fill=\"#c9a227\">GEO 42164 km</text>",
    "<text x=\"410\" y=\"150\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"13\" fill=\"#e8dcc0\">elipse de transferência a=", f0(at), " km</text>",
    "<text x=\"410\" y=\"432\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"14\" fill=\"#b8a888\">ARA 395 · relógio astronômico · anel de Hohmann</text>",
    "</svg>\n")
end function grafico-svg;

// ------------------------------------------------------------------
// Pagina HTML (relogio astronomico: aneis dourados, azul-noite chapado)
// ------------------------------------------------------------------
define function pagina-html () => (s :: <string>)
  let (dv1, dv2, total, tempo, at) =
    hohmann($mu-terra, 6778.0d0, 42164.0d0);
  let x1 = lagrange-x($mu-razao, 0.99d0);
  let x2 = lagrange-x($mu-razao, 1.01d0);
  cat("<!DOCTYPE html>\n<html lang=\"pt-BR\">\n<head>\n",
    "<meta charset=\"utf-8\">\n",
    "<title>ARA 395 — Mecânica celeste</title>\n",
    "<style>\n",
    "body{background:#0d1b2e;color:#e8dcc0;font-family:Georgia,serif;",
    "margin:0;padding:32px 16px;}\n",
    ".torre{max-width:760px;margin:0 auto;border:2px solid #c9a227;",
    "padding:28px 36px;background:#10233d;}\n",
    "h1{font-size:40px;margin:8px 0 2px;text-align:center;",
    "letter-spacing:2px;}\n",
    ".slogan{text-align:center;font-style:italic;color:#c9a227;",
    "font-size:19px;margin:0 0 6px;}\n",
    ".sub{text-align:center;color:#b8a888;font-size:14px;",
    "letter-spacing:3px;}\n",
    ".relogio{display:block;margin:18px auto;}\n",
    "table{width:100%;border-collapse:collapse;margin:14px 0;}\n",
    "td,th{border-bottom:1px solid #33507a;padding:7px 10px;",
    "text-align:left;font-size:16px;}\n",
    "th{color:#c9a227;letter-spacing:1px;}\n",
    ".rodape{text-align:center;color:#b8a888;font-size:13px;",
    "margin-top:18px;}\n",
    "code{color:#7fa3c8;}\n",
    "</style>\n</head>\n<body>\n<div class=\"torre\">\n",
    "<p class=\"sub\">RELÓGIO ASTRONÔMICO DA TORRE</p>\n",
    "<h1>ARA 395</h1>\n",
    "<p class=\"slogan\">O céu, em engrenagens</p>\n",
    "<svg class=\"relogio\" width=\"300\" height=\"300\" viewBox=\"0 0 300 300\">",
    "<circle cx=\"150\" cy=\"150\" r=\"142\" fill=\"none\" stroke=\"#c9a227\" stroke-width=\"3\"/>",
    "<circle cx=\"150\" cy=\"150\" r=\"118\" fill=\"none\" stroke=\"#c9a227\" stroke-width=\"1\"/>",
    "<circle cx=\"150\" cy=\"150\" r=\"92\" fill=\"none\" stroke=\"#7fa3c8\" stroke-width=\"1\"/>",
    "<circle cx=\"150\" cy=\"150\" r=\"64\" fill=\"none\" stroke=\"#c9a227\" stroke-width=\"2\"/>",
    "<circle cx=\"150\" cy=\"150\" r=\"30\" fill=\"#1d4e79\" stroke=\"#c9a227\" stroke-width=\"2\"/>",
    "<line x1=\"150\" y1=\"150\" x2=\"150\" y2=\"34\" stroke=\"#e8dcc0\" stroke-width=\"3\"/>",
    "<line x1=\"150\" y1=\"150\" x2=\"228\" y2=\"196\" stroke=\"#c9a227\" stroke-width=\"4\"/>",
    "<circle cx=\"150\" cy=\"32\" r=\"7\" fill=\"#c9a227\"/>",
    "<circle cx=\"242\" cy=\"150\" r=\"5\" fill=\"#e8dcc0\"/>",
    "<circle cx=\"150\" cy=\"268\" r=\"5\" fill=\"#7fa3c8\"/>",
    "<circle cx=\"58\" cy=\"150\" r=\"5\" fill=\"#e8dcc0\"/>",
    "<circle cx=\"150\" cy=\"150\" r=\"6\" fill=\"#c9a227\"/>",
    "</svg>\n",
    "<table>\n<tr><th>Anel</th><th>Leitura do relógio</th></tr>\n",
    "<tr><td>Kepler</td><td>Terra: T=", f3(periodo-dias(1.0d0)),
    " dias; Marte: T=", f1(periodo-dias(1.524d0)), " dias</td></tr>\n",
    "<tr><td>Vis-viva</td><td>LEO v=", f3(v-circular($mu-terra, 6778.0d0)),
    " km/s; GEO v=", f3(v-circular($mu-terra, 42164.0d0)),
    " km/s</td></tr>\n",
    "<tr><td>Hohmann</td><td>LEO para GEO: dv total=", f3(total),
    " km/s em ", f2(tempo / 3600.0d0), " h</td></tr>\n",
    "<tr><td>Lagrange</td><td>L1 a ",
    f0(abs(x1 - 1.0d0 + $mu-razao) * $ua-km), " km; L2 a ",
    f0(abs(x2 - 1.0d0 + $mu-razao) * $ua-km), " km da Terra</td></tr>\n",
    "<tr><td>n-corpos</td><td>figura-8 e leapfrog simplético ",
    "(veja <code>/api/ncorpos</code>)</td></tr>\n",
    "</table>\n",
    "<p>API JSON: <code>/api/resumo</code> <code>/api/kepler?a=1.524</code> ",
    "<code>/api/hohmann</code> <code>/api/lagrange</code> ",
    "<code>/api/ncorpos</code> <code>/api/orbitas</code></p>\n",
    "<p class=\"rodape\">ARA 395 · mecânica celeste em Dylan · ",
    "127.0.0.1:3950</p>\n",
    "</div>\n</body>\n</html>\n")
end function pagina-html;

// ------------------------------------------------------------------
// API JSON
// ------------------------------------------------------------------
define function api-json (rota :: <string>, parametro :: <string>)
 => (s :: <string>)
  select (rota by \=)
    "resumo" =>
      cat("{\"projeto\":\"ARA 395\",\"tema\":\"mecanica celeste\",",
          "\"linguagem\":\"Dylan\",\"periodo_terra_dias\":",
          f3(periodo-dias(1.0d0)), ",\"v_leo_km_s\":",
          f3(v-circular($mu-terra, 6778.0d0)), ",\"v_geo_km_s\":",
          f3(v-circular($mu-terra, 42164.0d0)), "}");
    "kepler" =>
      let (a, ok) = parse-numero(parametro);
      let a-uso = if (ok & a > 0.0d0) a else 1.0d0 end;
      let e = kepler-e(0.5d0, 1.0d0);
      cat("{\"a_ua\":", f3(a-uso), ",\"periodo_dias\":",
          f3(periodo-dias(a-uso)), ",\"periodo_anos\":",
          f6(periodo-dias(a-uso) / periodo-dias(1.0d0)),
          ",\"kepler_e05_m1\":", f6(e), "}");
    "hohmann" =>
      let (dv1, dv2, total, tempo, at) =
        hohmann($mu-terra, 6778.0d0, 42164.0d0);
      let (mdv1, mdv2, mtotal, mtempo, mat) =
        hohmann($mu-sol, $ua-km, 1.524d0 * $ua-km);
      cat("{\"leo_geo\":{\"dv1_km_s\":", f6(dv1), ",\"dv2_km_s\":",
          f6(dv2), ",\"dv_total_km_s\":", f6(total),
          ",\"tempo_h\":", f6(tempo / 3600.0d0), ",\"a_km\":", f1(at),
          "},\"terra_marte\":{\"dv_total_km_s\":", f6(mtotal),
          ",\"tempo_dias\":", f3(mtempo / 86400.0d0), "}}");
    "lagrange" =>
      let x1 = lagrange-x($mu-razao, 0.99d0);
      let x2 = lagrange-x($mu-razao, 1.01d0);
      let x3 = lagrange-x($mu-razao, -1.0d0);
      cat("{\"mu\":", f6($mu-razao), ",\"l1_x\":", f6(x1),
          ",\"l1_km_da_terra\":",
          f1(abs(x1 - 1.0d0 + $mu-razao) * $ua-km),
          ",\"l2_x\":", f6(x2), ",\"l2_km_da_terra\":",
          f1(abs(x2 - 1.0d0 + $mu-razao) * $ua-km),
          ",\"l3_x\":", f6(x3), ",\"hill_km\":", f1(raio-hill()),
          ",\"esfera_influencia_km\":", f1(esfera-influencia()), "}");
    "ncorpos" =>
      let (e0, e1, r-final, desvio) = dois-corpos(#t, 20000, 0.005d0);
      let (f0e, f1e, retorno) = figura8(6326, 0.001d0);
      cat("{\"leapfrog_desvio_max_energia\":", f6(desvio),
          ",\"leapfrog_r_final\":", f6(r-final),
          ",\"figura8_energia\":", f6(f0e),
          ",\"figura8_retorno\":", f6(retorno), "}");
    "orbitas" =>
      let itens = "";
      for (i from 0 below size($planetas))
        itens := cat(itens, if (i = 0) "" else "," end,
                     "{\"a_ua\":", f3($semieixos[i]),
                     ",\"periodo_dias\":",
                     f1(periodo-dias($semieixos[i])), "}");
      end for;
      cat("{\"planetas\":[", itens, "]}");
    otherwise =>
      "{\"erro\":\"rota desconhecida\"}";
  end select
end function api-json;

// ------------------------------------------------------------------
// Testes internos (ancoras conferidas independentemente em Python)
// ------------------------------------------------------------------
define variable *testes-total* :: <integer> = 0;
define variable *testes-falhas* :: <integer> = 0;

define function verificar (condicao :: <boolean>, nome :: <string>) => ()
  *testes-total* := *testes-total* + 1;
  if (~condicao)
    *testes-falhas* := *testes-falhas* + 1;
    linha(cat("FALHOU: ", nome));
  end if;
end function verificar;

define function aprox (a :: <double-float>, b :: <double-float>,
                       tol :: <double-float>, nome :: <string>) => ()
  verificar(abs(a - b) <= tol, nome);
end function aprox;

define function testes () => (falhas :: <integer>)
  *testes-total* := 0;
  *testes-falhas* := 0;
  // Kepler terceira lei
  aprox(periodo-dias(1.0d0), 365.257d0, 0.01d0, "periodo Terra");
  aprox(periodo-dias(0.387d0), 87.936d0, 0.01d0, "periodo Mercurio");
  aprox(periodo-dias(0.723d0), 224.546d0, 0.01d0, "periodo Venus");
  aprox(periodo-dias(1.524d0), 687.188d0, 0.01d0, "periodo Marte");
  aprox(periodo-dias(5.203d0), 4334.901d0, 0.05d0, "periodo Jupiter");
  aprox(periodo-dias(9.537d0), 10757.618d0, 0.1d0, "periodo Saturno");
  aprox(periodo-dias(19.19d0), 30705.126d0, 0.5d0, "periodo Urano");
  aprox(periodo-dias(30.07d0), 60228.018d0, 1.0d0, "periodo Netuno");
  aprox(periodo-dias(4.0d0) / periodo-dias(1.0d0), 8.0d0, 1.0d-9,
        "T proporcional a a^(3/2)");
  aprox(periodo-sinodico(periodo-dias(1.0d0), periodo-dias(1.524d0)),
        779.670d0, 0.01d0, "sinodico Terra-Marte");
  // Equacao de Kepler
  aprox(kepler-e(0.0d0, 2.0d0), 2.0d0, 1.0d-12, "Kepler e=0");
  aprox(kepler-e(0.5d0, 1.0d0), 1.498701d0, 1.0d-6, "Kepler e=0.5");
  aprox(kepler-e(0.0167d0, 1.0d0), 1.014179d0, 1.0d-6, "Kepler Terra");
  aprox(kepler-e(0.9d0, 0.5d0), 1.384413d0, 1.0d-6, "Kepler e=0.9");
  let e-teste = kepler-e(0.5d0, 1.0d0);
  aprox(e-teste - 0.5d0 * sin(e-teste), 1.0d0, 1.0d-12,
        "residuo Kepler");
  aprox(anomalia-verdadeira(0.5d0, e-teste), 2.030806d0, 1.0d-6,
        "anomalia verdadeira");
  aprox(anomalia-verdadeira(0.0d0, 1.3d0), 1.3d0, 1.0d-12,
        "anomalia circular");
  // vis-viva
  aprox(v-circular($mu-terra, 6778.0d0), 7.668636d0, 1.0d-6, "v LEO");
  aprox(v-circular($mu-terra, 42164.0d0), 3.074666d0, 1.0d-6, "v GEO");
  aprox(v-circular($mu-terra, 384400.0d0), 1.018303d0, 1.0d-6, "v Lua");
  aprox(v-circular($mu-sol, $ua-km), 29.784692d0, 1.0d-6, "v 1 UA");
  aprox(v-escape($mu-terra, 6778.0d0), 10.845089d0, 1.0d-6,
        "escape LEO");
  aprox(v-escape($mu-terra, 6778.0d0)
        / v-circular($mu-terra, 6778.0d0),
        sqrt(2.0d0), 1.0d-12, "escape = sqrt(2) circular");
  aprox(vis-viva($mu-terra, 6778.0d0, 6778.0d0),
        v-circular($mu-terra, 6778.0d0), 1.0d-12,
        "vis-viva circular");
  aprox(periodo-horas-terra(42164.0d0), 23.9343d0, 0.001d0,
        "periodo GEO dia sideral");
  aprox(periodo-horas-terra(6778.0d0), 1.5426d0, 0.001d0,
        "periodo LEO");
  aprox(vis-viva($mu-sol, $ua-km * 0.9833d0, $ua-km), 30.286320d0,
        1.0d-6, "Terra no perielio");
  aprox(vis-viva($mu-sol, $ua-km * 1.0167d0, $ua-km), 29.291372d0,
        1.0d-6, "Terra no afelio");
  // Hohmann LEO-GEO
  let (dv1, dv2, total, tempo, at) =
    hohmann($mu-terra, 6778.0d0, 42164.0d0);
  aprox(at, 24471.0d0, 1.0d-9, "Hohmann semieixo");
  aprox(dv1, 2.397509d0, 1.0d-6, "Hohmann dv1");
  aprox(dv2, 1.456501d0, 1.0d-6, "Hohmann dv2");
  aprox(total, 3.854009d0, 1.0d-6, "Hohmann total");
  aprox(tempo / 3600.0d0, 5.291223d0, 1.0d-6, "Hohmann tempo");
  verificar(dv1 > 0.0d0 & dv2 > 0.0d0, "Hohmann impulsos positivos");
  // Hohmann Terra-Marte
  let (mdv1, mdv2, mtotal, mtempo, mat) =
    hohmann($mu-sol, $ua-km, 1.524d0 * $ua-km);
  aprox(mat / $ua-km, 1.262d0, 1.0d-9, "Marte semieixo");
  aprox(mdv1, 2.946055d0, 1.0d-6, "Marte dv1");
  aprox(mdv2, 2.649982d0, 1.0d-6, "Marte dv2");
  aprox(mtotal, 5.596037d0, 1.0d-6, "Marte total");
  aprox(mtempo / 86400.0d0, 258.915d0, 0.01d0, "Marte tempo");
  // Lagrange
  let x1 = lagrange-x($mu-razao, 0.99d0);
  let x2 = lagrange-x($mu-razao, 1.01d0);
  let x3 = lagrange-x($mu-razao, -1.0d0);
  aprox(x1, 0.990027d0, 1.0d-6, "L1 x");
  aprox(x2, 1.010034d0, 1.0d-6, "L2 x");
  aprox(x3, -1.000001d0, 1.0d-6, "L3 x");
  aprox(abs(x1 - 1.0d0 + $mu-razao) * $ua-km, 1491553.0d0, 2.0d0,
        "L1 km da Terra");
  aprox(abs(x2 - 1.0d0 + $mu-razao) * $ua-km, 1501533.0d0, 2.0d0,
        "L2 km da Terra");
  verificar(abs(f-lagrange($mu-razao, x1)) < 1.0d-10, "L1 equilibrio");
  verificar(abs(f-lagrange($mu-razao, x2)) < 1.0d-10, "L2 equilibrio");
  verificar(abs(f-lagrange($mu-razao, x3)) < 1.0d-10, "L3 equilibrio");
  verificar($mu-razao < 0.0385208965d0, "Routh L4/L5 estaveis");
  aprox(raio-hill(), 1496559.0d0, 2.0d0, "raio de Hill");
  aprox(esfera-influencia(), 924647.0d0, 2.0d0, "esfera de influencia");
  verificar(x1 < 1.0d0 - $mu-razao & x2 > 1.0d0 - $mu-razao,
            "L1 dentro, L2 fora");
  // n-corpos
  let (e0, e1, r-final, desvio) = dois-corpos(#t, 20000, 0.005d0);
  aprox(e0, -0.5d0, 1.0d-12, "dois corpos E0");
  verificar(desvio < 1.0d-9, "leapfrog conserva energia");
  aprox(r-final, 1.0d0, 1.0d-5, "leapfrog raio final");
  aprox(e1, -0.5d0, 1.0d-9, "leapfrog energia final");
  let (ee0, ee1, er, edesvio) = dois-corpos(#f, 20000, 0.005d0);
  verificar(ee1 > -0.4d0, "Euler perde energia (sobe)");
  verificar(er > 1.5d0, "Euler espirala para fora");
  verificar(edesvio > 0.1d0, "Euler desvio grande");
  let (f0e, f1e, retorno) = figura8(6326, 0.001d0);
  aprox(f0e, -1.287142d0, 1.0d-6, "figura-8 energia");
  verificar(abs(f1e - f0e) < 1.0d-9, "figura-8 energia conservada");
  verificar(retorno < 0.001d0, "figura-8 retorno apos periodo");
  verificar(retorno > 0.0d0, "figura-8 retorno positivo");
  // formatacao e parse
  verificar(fmt(3.854009d0, 3) = "3.854", "fmt 3 casas");
  verificar(fmt(-0.5d0, 6) = "-0.500000", "fmt negativo");
  verificar(fmt(1491552.5d0, 0) = "1491553", "fmt arredonda");
  verificar(fmt(0.010037d0, 6) = "0.010037", "fmt zeros a esquerda");
  let (v1, ok1) = parse-numero("1.524");
  verificar(ok1 & abs(v1 - 1.524d0) < 1.0d-12, "parse 1.524");
  let (v2, ok2) = parse-numero("abc");
  verificar(~ok2, "parse invalido");
  let (v3, ok3) = parse-numero("-2.5");
  verificar(ok3 & abs(v3 + 2.5d0) < 1.0d-12, "parse negativo");
  // grafico, pagina, api
  verificar(size(grafico-svg()) > 1000, "grafico tamanho");
  verificar(size(pagina-html()) > 1000, "pagina tamanho");
  verificar(size(api-json("resumo", "")) > 50, "api resumo");
  verificar(size(api-json("hohmann", "")) > 50, "api hohmann");
  verificar(size(api-json("lagrange", "")) > 50, "api lagrange");
  verificar(size(api-json("orbitas", "")) > 100, "api orbitas");
  linha(cat("Testes Dylan: ",
            integer-to-string(*testes-total* - *testes-falhas*), "/",
            integer-to-string(*testes-total*), " passaram"));
  *testes-falhas*
end function testes;

// ------------------------------------------------------------------
// CLI
// ------------------------------------------------------------------
define function ajuda () => ()
  linha("ARA 395 — Mecânica celeste em Dylan");
  linha("Uso: ara395 <comando> [argumento]");
  linha("  --version      ARA 395 1.0.0");
  linha("  demo           demonstração determinística completa");
  linha("  planetas       terceira lei de Kepler nos oito planetas");
  linha("  kepler [a]     equação de Kepler; com a em UA, período");
  linha("  visviva        velocidades orbitais (LEO, GEO, Lua)");
  linha("  hohmann        transferências LEO-GEO e Terra-Marte");
  linha("  lagrange       pontos de Lagrange Sol-Terra");
  linha("  ncorpos        leapfrog, Euler e figura-8 de três corpos");
  linha("  grafico        SVG da transferência de Hohmann (stdout)");
  linha("  pagina         página HTML do relógio (stdout)");
  linha("  api <rota> [a] JSON: resumo, kepler, hohmann, lagrange,");
  linha("                 ncorpos, orbitas");
  linha("  testes         verificações internas em Dylan");
  linha("  ajuda          esta ajuda");
  linha("Web: make serve -> http://127.0.0.1:3950");
end function ajuda;

define function main () => ()
  let args = application-arguments();
  let comando = if (size(args) > 0) args[0] else "demo" end;
  select (comando by \=)
    "--version" => linha("ARA 395 1.0.0");
    "demo" => demo();
    "planetas" => secao-planetas();
    "kepler" =>
      if (size(args) > 1)
        let (a, ok) = parse-numero(args[1]);
        if (ok & a > 0.0d0)
          linha(cat("a=", f3(a), " UA: T=", f3(periodo-dias(a)),
                    " dias (",
                    f6(periodo-dias(a) / periodo-dias(1.0d0)),
                    " anos)"));
        else
          linha("uso: ara395 kepler <a em UA, positivo>");
          exit-application(2);
        end if;
      else
        secao-kepler();
      end if;
    "visviva" => secao-visviva();
    "hohmann" => secao-hohmann();
    "lagrange" => secao-lagrange();
    "ncorpos" => secao-ncorpos();
    "grafico" => format-out("%s", grafico-svg());
    "pagina" => format-out("%s", pagina-html());
    "api" =>
      let rota = if (size(args) > 1) args[1] else "resumo" end;
      let parametro = if (size(args) > 2) args[2] else "1" end;
      linha(api-json(rota, parametro));
    "testes" =>
      if (testes() > 0)
        exit-application(1);
      end if;
    "ajuda" => ajuda();
    "--help" => ajuda();
    otherwise =>
      linha(cat("comando desconhecido: ", comando));
      ajuda();
      exit-application(2);
  end select;
  force-output(*standard-output*);
end function main;

main();
