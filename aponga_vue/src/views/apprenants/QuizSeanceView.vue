<script setup>
import { ref, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import BarreNavigation from '../../components/BarreNavigation.vue'
import { quizDeLaSeance, soumettreQuiz } from '../../services/api.js'

const route = useRoute()
const quiz = ref(null)
const reponses = ref({}) // { idQuestion: [idChoix, ...] }
const resultat = ref(null)
const erreur = ref('')

onMounted(async () => {
  try {
    quiz.value = await quizDeLaSeance(route.params.id)
    // Une question à choix multiple reçoit un tableau, une question unique un seul identifiant
    for (const q of quiz.value.questions) {
      reponses.value[q.id] = q.type === 'multiple' ? [] : null
    }
  } catch (e) {
    erreur.value = e.message
  }
})

function basculer(question, idChoix) {
  if (question.type === 'unique') {
    reponses.value[question.id] = [idChoix]
    return
  }
  const liste = reponses.value[question.id]
  const i = liste.indexOf(idChoix)
  if (i >= 0) liste.splice(i, 1)
  else liste.push(idChoix)
}

async function envoyer() {
  erreur.value = ''
  const envoi = {}
  for (const [id, valeur] of Object.entries(reponses.value)) {
    envoi[id] = valeur ?? []
  }
  try {
    resultat.value = await soumettreQuiz(quiz.value.id_quiz, envoi)
  } catch (e) {
    erreur.value = e.message
  }
}
</script>

<template>
  <BarreNavigation />

  <main class="page">
    <p v-if="erreur" class="erreur" role="alert">{{ erreur }}</p>

    <template v-if="resultat">
      <h1>Quiz terminé</h1>
      <p>Votre score : <strong>{{ resultat.score }} / {{ resultat.total }}</strong></p>
    </template>

    <template v-else-if="quiz">
      <h1>{{ quiz.titre }}</h1>

      <section v-for="(q, index) in quiz.questions" :key="q.id" class="question">
        <p class="enonce">{{ index + 1 }}. {{ q.enonce }}</p>
        <label v-for="c in q.choix" :key="c.id" class="choix">
          <input
            :type="q.type === 'multiple' ? 'checkbox' : 'radio'"
            :name="`q${q.id}`"
            :checked="q.type === 'multiple' ? reponses[q.id].includes(c.id) : reponses[q.id]?.[0] === c.id"
            @change="basculer(q, c.id)"
          />
          {{ c.libelle }}
        </label>
      </section>

      <button type="button" @click="envoyer">Envoyer mes réponses</button>
    </template>
  </main>
</template>

<style scoped>
.page { padding: 16px; max-width: 760px; margin: 0 auto; }
.question { margin: 20px 0; padding: 12px; border: 1px solid #ddd; border-radius: 6px; }
.enonce { font-weight: 600; }
.choix { display: block; margin: 6px 0; }
.erreur { color: #b00020; }
</style>
