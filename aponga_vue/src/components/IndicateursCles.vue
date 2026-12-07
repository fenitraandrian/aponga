<script setup>
import { ref, onMounted } from 'vue'
import { listerIndicateurs } from '@/services/api.js'

const indicateurs = ref(null)
const erreur = ref('')

const cartes = [
  { cle: 'apprenants_actifs', libelle: 'Apprenants actifs' },
  { cle: 'seances_a_venir', libelle: 'Séances à venir' },
  { cle: 'inscriptions_du_mois', libelle: 'Inscriptions du mois' },
  { cle: 'encaissements_du_mois', libelle: 'Encaissements du mois', montant: true },
  { cle: 'depots_a_valider', libelle: 'Dépôts à valider' },
  { cle: 'abonnements_expirant', libelle: 'Abonnements expirant sous 7 jours' },
]

function formater(valeur, montant) {
  if (valeur === null || valeur === undefined) return '—'
  return montant ? `${Number(valeur).toLocaleString('fr-FR')} Ar` : valeur
}

onMounted(async () => {
  try {
    indicateurs.value = await listerIndicateurs()
  } catch {
    erreur.value = 'Impossible de charger les indicateurs.'
  }
})
</script>

<template>
  <section class="indicateurs">
    <p v-if="erreur" class="erreur">{{ erreur }}</p>
    <div v-else class="grille">
      <article v-for="c in cartes" :key="c.cle" class="carte">
        <span class="libelle">{{ c.libelle }}</span>
        <strong class="valeur">{{ formater(indicateurs?.[c.cle], c.montant) }}</strong>
      </article>
    </div>
  </section>
</template>

<style scoped>
.grille {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
  gap: 12px;
}
.carte {
  background: #fff;
  border: 1px solid #e3e6ee;
  border-radius: 8px;
  padding: 14px 16px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.libelle { font-size: 0.85rem; color: #555; }
.valeur { font-size: 1.5rem; color: #0b1530; }
.erreur { color: #b00020; }
</style>
