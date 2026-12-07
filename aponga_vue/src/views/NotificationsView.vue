<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import BarreNavigation from '../components/BarreNavigation.vue'
import {
  listerNotifications,
  marquerNotificationLue,
  marquerToutesNotificationsLues,
} from '../services/api.js'

const router = useRouter()
const notifications = ref([])
const erreur = ref('')

function initiale(auteur) {
  return (auteur || 'A').trim().charAt(0).toUpperCase()
}

// « il y a 5 min », « il y a 3 h », puis la date
function depuis(date) {
  const minutes = Math.floor((Date.now() - new Date(date)) / 60000)
  if (minutes < 1) return "à l'instant"
  if (minutes < 60) return `il y a ${minutes} min`
  const heures = Math.floor(minutes / 60)
  if (heures < 24) return `il y a ${heures} h`
  return new Date(date).toLocaleDateString('fr-FR', { day: 'numeric', month: 'short' })
}

async function charger() {
  const donnees = await listerNotifications()
  notifications.value = donnees.notifications
}

// Un clic marque comme lue, puis ouvre la page concernée
async function ouvrir(n) {
  if (!n.lue) {
    try {
      await marquerNotificationLue(n.id)
      n.lue = true
    } catch (e) {
      erreur.value = e.message
      return
    }
  }
  if (n.lien) router.push(n.lien)
}

async function toutLire() {
  try {
    await marquerToutesNotificationsLues()
    notifications.value.forEach((n) => (n.lue = true))
  } catch (e) {
    erreur.value = e.message
  }
}

onMounted(() => charger().catch((e) => (erreur.value = e.message)))
</script>

<template>

  <BarreNavigation />

  <main class="page">
    <div class="entete">
      <h1>Notifications</h1>
      <button
        v-if="notifications.some((n) => !n.lue)"
        class="lien-action"
        @click="toutLire"
      >
        Tout marquer comme lu
      </button>
    </div>

    <p v-if="erreur" class="erreur">{{ erreur }}</p>

    <ul class="liste">
      <li
        v-for="n in notifications"
        :key="n.id"
        :class="['ligne', { lue: n.lue }]"
        role="button"
        tabindex="0"
        @click="ouvrir(n)"
        @keydown.enter="ouvrir(n)"
      >
        <div class="avatar">{{ initiale(n.auteur) }}</div>

        <div class="corps">
          <p>
            <strong>{{ n.auteur || 'APONGA' }}</strong>
            {{ n.message }}
          </p>
          <small>{{ depuis(n.cree_le) }}</small>
        </div>

        <span v-if="!n.lue" class="point" aria-label="Non lue"></span>
      </li>

      <li v-if="!notifications.length" class="vide">Aucune notification.</li>
    </ul>
  </main>
</template>

<style scoped>
.page {
  max-width: 640px;
  margin: 0 auto;
  padding: 16px;
}

.entete {
  display: flex;
  justify-content: space-between;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px;
}

.lien-action {
  background: none;
  border: none;
  color: var(--couleur-principale);
  font-weight: 600;
  cursor: pointer;
  padding: 4px 0;
}

.liste {
  list-style: none;
  padding: 0;
  margin: 12px 0 0;
}

.ligne {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 12px;
  margin-bottom: 6px;
  border-radius: 10px;
  cursor: pointer;
  background: #e7f0ff;
  color: var(--couleur-texte);
}

.ligne:hover {
  filter: brightness(0.97);
}

/* Lue : fond gris, texte plus clair, mais toujours lisible */
.ligne.lue {
  background: #f3f4f6;
  color: #6b7280;
}

.avatar {
  flex-shrink: 0;
  width: 44px;
  height: 44px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--couleur-principale);
  color: #fff;
  font-weight: 700;
  font-size: 1.1rem;
}

.ligne.lue .avatar {
  background: #b8bfcc;
}

.corps {
  flex: 1;
  min-width: 0;
}

.corps p {
  margin: 0 0 2px;
  line-height: 1.35;
}

.corps small {
  opacity: 0.8;
}

.point {
  flex-shrink: 0;
  width: 10px;
  height: 10px;
  border-radius: 50%;
  background: var(--couleur-principale);
}

.vide {
  padding: 16px;
  color: #6b7280;
}

.erreur {
  color: #b00020;
}
</style>
