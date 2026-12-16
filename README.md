# Munchausen

Ambienti di lavoro che si compongono, e i motori di avit-io provati insieme.

Il barone di Münchhausen si tira fuori dalla palude per i capelli, col cavallo stretto fra le
ginocchia. Questo repository fa lo stesso: ci si lavora in una shell fatta con la libreria che offre.

```nix
{
  inputs.munchausen.url = "github:avit-io/munchausen";

  outputs = { munchausen, ... }:
    munchausen.lib.env.mkFlake { } ({ b, lib, ... }:
      lib.pipe b.empty [
        (b.withNix { })
        (b.withUtils { })
      ]);
}
```

Il libro, *Per i capelli*, racconta come si usa e come si fa proprio: è in [libro/](libro/README.org), e
come sito si costruisce con `nix build .#site`.

Un progetto nuovo: `nix flake init -t github:avit-io/munchausen`, poi `direnv allow`.

## L'idea

Una shell è una lista di pezzi, e ogni `withX` ne aggiunge uno. Munchausen li valuta insieme, e ne
fa una shell e un formatter.

1. **I pezzi si vedono.** `ctx.hasCap "go"` dice se un altro porta già Go: non serve portarlo due volte.
2. **Un refuso è un errore.** Un pezzo con una chiave che non si conosce ferma la valutazione.
3. **La shell è chiusa.** Chi esporta `LD_LIBRARY_PATH` e simili è rifiutato: cambierebbe le librerie
   a ogni processo, anche a quelli del sistema.

Per ora i pezzi sono due, `withNix` e `withUtils`: c'è la struttura, e gli altri entrano uno alla volta,
quando sono quelli giusti.

`withCustom (ctx: { shell.buildInputs = [ ctx.pkgs.hello ]; })` è il pezzo che manca.

## Farlo proprio

Munchausen non sa di chi è: dà il meccanismo, e le abitudini le mette chi lo usa. Non serve un fork,
la libreria si estende:

```nix
lib.env = munchausen.lib.env.extend (final: prev: {
  # Un default cambiato.
  withUtils = args: prev.withUtils ({ includeHttp = false; } // args);
  # Un pezzo nuovo.
  withShop = { }: final.register (ctx: { shell.buildInputs = [ ctx.pkgs.hello ]; });
});
```

`mkFlake` dà ai progetti la libreria estesa, quindi `b.withUtils` è già quello. Ciò che gli si dice in
più, `mkFlake { shop = "…"; }`, arriva ai pezzi in `ctx.shop`.

## I motori

[Ocra](https://github.com/avit-io/ocra), [Sinopia](https://github.com/avit-io/sinopia),
[Bardo](https://github.com/avit-io/bardo), [Concione](https://github.com/avit-io/concione),
[Intonaco](https://github.com/avit-io/intonaco), [Brancaleone](https://github.com/avit-io/brancaleone) e
[Messo](https://github.com/avit-io/messo) stanno qui con versioni che vanno d'accordo: i loro test girano
con quelle, e il lock ne ha una copia sola. Chi li vuole tutti segue questi:
`inputs.concione.follows = "munchausen/concione"`.

## Le prove

`nix flake check`. Su GitHub Actions si entra anche nelle shell, quella di qui e quella del template, e
se ne lanciano gli strumenti.
