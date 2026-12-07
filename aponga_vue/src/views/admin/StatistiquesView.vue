<script setup>
import { ref, computed, onMounted } from 'vue'
import BarreNavigation from '../../components/BarreNavigation.vue'
import {
  listerEffectifs,
  listerSeancesStats,
  listerFinancesStats,
  urlExportEtat,
  urlExportPdf ,
} from '../../services/api.js'

const aujourdhui = new Date().toISOString().slice(0, 10)
const du = ref(`${new Date().getFullYear()}-01-01`)
const au = ref(aujourdhui)
const onglet = ref('effectifs')
const lignes = ref([])
const erreur = ref('')
const chargement = ref(false)

const colonnes = {
  effectifs: [
    { cle: 'niveau', titre: 'Niveau' },
    { cle: 'apprenants', titre: 'Apprenants' },
  ],
  seances: [
    { cle: 'date_debut', titre: 'Date', format: (v) => new Date(v).toLocaleString('fr-FR') },
    { cle: 'unite', titre: 'Unité' },
    { cle: 'inscrits', titre: 'Inscrits' },
    { cle: 'capacite', titre: 'Capacité', format: (v) => v ?? 'Illimitée' },
  ],
  finances: [
    { cle: 'mois', titre: 'Mois' },
    { cle: 'niveau', titre: 'Niveau' },
    { cle: 'paiements', titre: 'Paiements' },
    { cle: 'total', titre: 'Total (Ar)', format: (v) => Number(v).toLocaleString('fr-FR') },
  ],
}

const totalFinances = computed(() =>
  lignes.value.reduce((somme, l) => somme + Number(l.total), 0)
)

async function charger() {
  erreur.value = ''
  chargement.value = true
  try {
    if (onglet.value === 'effectifs') {
      lignes.value = (await listerEffectifs()).lignes
    } else if (onglet.value === 'seances') {
      lignes.value = (await listerSeancesStats(du.value, au.value)).lignes
    } else {
      lignes.value = (await listerFinancesStats(du.value, au.value)).lignes
    }
  } catch (e) {
    lignes.value = []
    erreur.value = e.message
  } finally {
    chargement.value = false
  }
}

function changerOnglet(nouvel) {
  onglet.value = nouvel
  charger()
}

function exporter() {
  window.open(urlExportEtat(onglet.value, du.value, au.value), '_blank')
}

function exporterPdf() {
  window.open(urlExportPdf(onglet.value, du.value, au.value), '_blank')
}

onMounted(charger)
</script>

<template>

  <BarreNavigation />

  <main class="page">
    <h1>États et statistiques</h1>

    <nav class="onglets">
      <button :class="{ actif: onglet === 'effectifs' }" @click="changerOnglet('effectifs')">Effectifs</button>
      <button :class="{ actif: onglet === 'seances' }" @click="changerOnglet('seances')">Séances</button>
      <button :class="{ actif: onglet === 'finances' }" @click="changerOnglet('finances')">Finances</button>
    </nav>

    <div v-if="onglet !== 'effectifs'" class="periode">
      <label>Du <input v-model="du" type="date" /></label>
      <label>Au <input v-model="au" type="date" /></label>
      <button @click="charger">Actualiser</button>
    </div>

    <div class="actions">
      <button class="secondaire" @click="exporter">Exporter en CSV</button>
      <button class="bouton-secondaire" @click="exporterPdf">Exporter en PDF</button>
    </div>

    <p v-if="erreur" class="erreur">{{ erreur }}</p>
    <p v-if="chargement">Chargement…</p>

    <table v-if="lignes.length">
      <thead>
        <tr>
          <th v-for="c in colonnes[onglet]" :key="c.cle">{{ c.titre }}</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="(l, i) in lignes" :key="i">
          <td v-for="c in colonnes[onglet]" :key="c.cle">
            {{ c.format ? c.format(l[c.cle]) : l[c.cle] }}
          </td>
        </tr>
      </tbody>
      <tfoot v-if="onglet === 'finances'">
        <tr>
          <th colspan="3">Total</th>
          <th>{{ totalFinances.toLocaleString('fr-FR') }}</th>
        </tr>
      </tfoot>
    </table>

    <p v-else-if="!chargement && !erreur">Aucune donnée pour cette période.</p>
  </main>
</template>

<style scoped>
.page { padding: 16px; max-width: 900px; margin: 0 auto; }
.onglets { display: flex; gap: 8px; margin-bottom: 16px; }
.onglets button { background: #fff; color: var(--couleur-principale); border: 1px solid var(--couleur-principale); }
.onglets button.actif { background: var(--couleur-principale); color: #fff; }
.periode { display: flex; gap: 12px; align-items: end; flex-wrap: wrap; margin-bottom: 12px; }
.periode label { display: grid; gap: 4px; }
.actions { margin-bottom: 12px; }
.secondaire { background: #fff; color: var(--couleur-principale); border: 1px solid var(--couleur-principale); }
table { width: 100%; border-collapse: collapse; background: #fff; }
th, td { text-align: left; padding: 8px; border-bottom: 1px solid #ddd; }
tfoot th { font-weight: 700; }
.erreur { color: #b00020; }
</style>
