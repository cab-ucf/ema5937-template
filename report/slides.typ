// Final talk: typst compile --root . report/slides.typ report/slides.pdf
#import "@preview/touying:0.8.0": *
#import themes.metropolis: *

#let R = json("/results/results.json")
#let ds = R.dataset
#let f(x, d: 3) = str(calc.round(decimal(str(x)), digits: d))
#let pct(x) = str(calc.round(x * 100, digits: 1)) + "%"
#let kms(x) = if x == none [—] else [#f(x, d: 1)]
#let dv(k) = f(calc.max(..R.lines.map(l => calc.abs(l.at(k)))), d: 1)
#let fig(name, ..args) = align(center, image("/figures/" + name, ..args))

#set text(font: "New Computer Modern")
#set table(inset: (x: 0.8em, y: 0.4em))
#show table: align.with(center)
#show: metropolis-theme.with(config-info(
  title: [SVD, PCA, LDA, SVM, an MLP and the Rydberg formula on SDSS spectra],
  subtitle: [EMA 5937 final presentation],
  author: [Your Name],
  date: datetime(year: 2026, month: 12, day: 8),
))

#title-slide(extra: text(gray)[#ds.n_rows spectra · #R.config.plates plates ·
  generated #R.generated_utc])

== Question

Each SDSS spectrum is #ds.n_features flux pixels, labelled STAR / GALAXY / QSO
with a redshift $z$ by the SDSS pipeline.

- Can classical ML recover the *class* and *redshift* from flux alone?
- How few dimensions carry the signal?
- Does the Rydberg formula still locate hydrogen in distant galaxies?

== Data & ETL

`just → podman → make → etl → analysis → typst`: plates fetched once, shared
over irohds, loaded into DuckDB.

#table(columns: 3, stroke: none, align: (left, left, right),
  table.hline(),
  table.header([*table*], [*one row per*], [*rows*]),
  table.hline(stroke: 0.5pt),
  `plate`, [SDSS plate], [#R.config.plates],
  `spectrum`, [spectrum: class, $z$, flux], [#ds.n_rows],
  `line`, [Balmer line: Rydberg & NIST], [#R.lines.len()],
  `line_fit`, [line found in a galaxy], [#R.lines.map(l => l.n).sum()],
  table.hline())

#align(center, ds.classes.pairs().map(((k, v)) => [#raw(k) #v]).join(" · "))

== Methods

+ Divide each spectrum by its median flux, standardize pixels.
+ Randomized SVD / PCA to $k = #R.config.n_components$ components.
+ On those components: LDA, SVM (SVC / SVR), MLP (128–64).
+ Stratified 80/20 split: #ds.n_train train, #ds.n_test test.

Classification of class; regression of redshift.

== SVD & PCA

#grid(columns: (1.5fr, 1fr), gutter: 1em, align: horizon,
  image("/figures/svd.png"), image("/figures/pca.png"))

Rank #R.config.n_components leaves #pct(R.svd.recon_error_at_k) of the norm;
two PCs explain #pct(R.pca.explained_2), all #R.config.n_components
#pct(R.pca.explained_k).

== LDA

#grid(columns: (1.2fr, 1fr), gutter: 1em, align: horizon,
  image("/figures/lda.png"),
  [Fisher's linear projection of the test set.\
   Accuracy *#f(R.lda.acc)*.])

== SVM

#fig("svm.png", height: 72%)
SVC accuracy *#f(R.svm.acc)* · SVR MAE #f(R.svm.mae), $R^2$ #f(R.svm.r2)

== MLP

#fig("mlp.png", height: 72%)
Accuracy *#f(R.mlp.acc)* · MAE #f(R.mlp.mae), $R^2$ #f(R.mlp.r2)

== Physics check: Balmer lines

Rydberg (theory) vs NIST (lab) vs #R.lines.map(l => l.n).sum() galaxy line fits:
$ 1 / lambda = R_H (1 / 2^2 - 1 / n^2) $

#text(0.85em, table(columns: 6, stroke: none, align: (left,) + (right,) * 5,
  table.hline(),
  table.header([*line*], [*Rydberg (Å)*], [*NIST (Å)*], [*Δv theory*],
    [*galaxies*], [*Δv galaxy*]),
  table.hline(stroke: 0.5pt),
  ..R.lines.map(l => ([#l.name], [#f(l.rydberg, d: 2)], [#f(l.nist, d: 2)],
    [#f(l.dv_theory, d: 1)], [#l.n], [#kms(l.dv_median) ± #kms(l.dv_mad)]))
    .flatten(),
  table.hline()))
#text(0.7em)[Δv in km/s: theory vs lab; one galaxy line vs pipeline
  (median ± MAD).]

== Physics check: galaxies

#fig("lines.png", height: 72%)
One line alone: median offset from the pipeline ≤ #dv("dv_median") km/s.

== Results

#text(1.2em, table(columns: 4, align: (left, right, right, right), stroke: none,
  table.hline(),
  table.header([*model*], [*accuracy*], [*MAE ($z$)*], [*$R^2$*]),
  table.hline(stroke: 0.5pt),
  [LDA], [#f(R.lda.acc)], [—], [—],
  [SVM], [#f(R.svm.acc)], [#f(R.svm.mae)], [#f(R.svm.r2)],
  [MLP], [#f(R.mlp.acc)], [#f(R.mlp.mae)], [#f(R.mlp.r2)],
  table.hline()))

Held out: #ds.n_test spectra.

== Takeaways & limitations

- #R.config.n_components of #ds.n_features dimensions carry the class.
- Class: SVM #f(R.svm.acc) and MLP #f(R.mlp.acc) beat linear LDA #f(R.lda.acc).
- Redshift is harder: $R^2$ #f(R.svm.r2) (SVR) vs #f(R.mlp.r2) (MLP).
- Rydberg and NIST agree to #dv("dv_theory") km/s.
- Limits: #R.config.plates plates, pipeline labels as truth, no CNN.

#focus-slide[Thank you]
