<script setup>
import { ref, onMounted, onBeforeUnmount } from 'vue'
import {
  Chart, BarController, BarElement, CategoryScale, LinearScale, Tooltip, Legend,
} from 'chart.js'
import { listerEffectifs, listerFinancesStats, listerSeancesStats } from '@/services/api.js'

Chart.register(BarController, BarElement, CategoryScale, LinearScale, Tooltip, Legend)

const annee = new Date().getFullYear()
const du = `${annee}-01-01`
const au = new Date().toLocaleDateString('sv-SE') // format AAAA-MM-JJ, heure locale

const cEffectifs = ref(null)
const cSeances = ref(null)
const cFinances = ref(null)
const erreur = ref('')
const graphiques = []

// Premier champ = libellé, dernier champ = valeur (ordre des colonnes renvoyées par le serveur)
function extraire(lignes, cleLibelle, cleValeur) {
  if (!lignes?.length) return { labels: [], valeurs: [] }
  const cles = Object.keys(lignes[0])
  const kL = cleLibelle ?? cles[0]
  const kV = cleValeur ?? cles[cles.length - 1]
  return {
    labels: lignes.map((l) => String(l[kL] ?? '')),
    valeurs: lignes.map((l) => Number(l[kV] ?? 0)),
  }
}

function tracer(canvas, labels, valeurs, libelle) {
  return new Chart(canvas, {
    type: 'bar',
    data: {
      labels,
      datasets: [{ label: libelle, data: valeurs, backgroundColor: '#0b1530' }],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: { y: { beginAtZero: true, ticks: { precision: 0 } } },
    },
  })
}

// MODIFICATION : début (onMounted)
onMounted(async () => {
  try {
    const [effectifs, seances, finances] = await Promise.all([
      listerEffectifs(),
      listerSeancesStats(du, au),
      listerFinancesStats(du, au),
    ])

    const e = extraire(effectifs.lignes, 'niveau', 'apprenants')
    graphiques.push(tracer(cEffectifs.value, e.labels, e.valeurs, 'Apprenants'))

    const s = extraire(seances.lignes, 'unite', 'inscrits')
    graphiques.push(tracer(cSeances.value, s.labels, s.valeurs, 'Inscrits'))

    // Finances : une ligne par mois et par niveau, on additionne les totaux par mois
    const parMois = {}
    for (const l of finances.lignes ?? []) {
      parMois[l.mois] = (parMois[l.mois] ?? 0) + Number(l.total ?? 0)
    }
    const mois = Object.keys(parMois).sort()
    graphiques.push(tracer(cFinances.value, mois, mois.map((m) => parMois[m]), 'Encaissements'))
  } catch {
    erreur.value = 'Impossible de charger les graphiques.'
  }
})
// MODIFICATION : fin (onMounted)

onBeforeUnmount(() => graphiques.forEach((g) => g.destroy()))
</script>

<template>
  <section class="graphiques">
    <p v-if="erreur" class="erreur">{{ erreur }}</p>
    <div v-else class="grille">
      <article class="carte">
        <h3>Effectifs par niveau</h3>
        <div class="zone"><canvas ref="cEffectifs"></canvas></div>
      </article>
      <article class="carte">
        <h3>Inscrits par séance</h3>
        <div class="zone"><canvas ref="cSeances"></canvas></div>
      </article>
      <article class="carte">
        <h3>Encaissements par mois</h3>
        <div class="zone"><canvas ref="cFinances"></canvas></div>
      </article>
    </div>
  </section>
</template>

<style scoped>
.grille {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
  gap: 12px;
}
.carte {
  background: #fff;
  border: 1px solid #e3e6ee;
  border-radius: 8px;
  padding: 14px 16px;
}
.carte h3 { font-size: 1rem; margin: 0 0 8px; color: #0b1530; }
.zone { position: relative; height: 260px; }
.erreur { color: #b00020; }
</style>
