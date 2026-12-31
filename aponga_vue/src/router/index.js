import { createRouter, createWebHistory } from 'vue-router'
import LoginView from '../views/LoginView.vue'
import RegisterView from '../views/RegisterView.vue'
import ForgotPasswordView from '../views/ForgotPasswordView.vue'
import ResetPasswordView from '../views/ResetPasswordView.vue'
import HomeView from '../views/HomeView.vue'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/', redirect: '/essai' },
    { path: '/connexion', name: 'connexion', component: LoginView },
    { path: '/inscription', name: 'inscription', component: RegisterView },
    { path: '/mot-de-passe-oublie', name: 'mot-de-passe-oublie', component: ForgotPasswordView },
    { path: '/reinitialiser', name: 'reinitialiser', component: ResetPasswordView },
    { path: '/accueil', name: 'accueil', component: HomeView },
    {path: '/admin/roles',name: 'gestion-roles',component: () => import('../views/gestion_role/GestionRolesView.vue'),},
    {path: '/a-propos',name: 'a-propos',component: () => import('../views/AProposView.vue'),},
    {path: '/pedagogie',name: 'pedagogie',component: () => import('../views/pedagogie/PedagogieView.vue'),},
    {path: '/pedagogie/nouvelle',name: 'pedagogie-nouvelle',component: () => import('../views/pedagogie/FormulaireEtudeView.vue'),},
    {path: '/pedagogie/:id/modifier',name: 'pedagogie-modifier',component: () => import('../views/pedagogie/FormulaireEtudeView.vue'),},
    {path: '/pedagogie/:id',name: 'pedagogie-detail',component: () => import('../views/pedagogie/PedagogieDetailView.vue'),},
    {path: '/activites/:id',name: 'activite-detail',component: () => import('../views/pedagogie/ActiviteDetailView.vue'),},

    {path: '/niveaux',name: 'niveaux',component: () => import('../views/niveaux/NiveauxView.vue'),},
    {path: '/niveaux/nouveau',name: 'niveau-nouveau',component: () => import('../views/niveaux/NiveauFormulaireView.vue'),},
    {path: '/niveaux/:id/modifier',name: 'niveau-modifier',component: () => import('../views/niveaux/NiveauFormulaireView.vue'),},

    {path: '/apprenants',name: 'apprenants',component: () => import('../views/apprenants/ApprenantsView.vue'),},
    {path: '/apprenants/:id',name: 'apprenant-detail',component: () => import('../views/apprenants/ApprenantDetailView.vue'),},
    {path: '/apprenants/:id/modifier',name: 'apprenant-modifier',component: () => import('../views/apprenants/ApprenantFormulaireView.vue'),},

    {path: '/planning',name: 'planning',component: () => import('../views/seances/PlanningView.vue'),},

    {path: '/unites/:id/contenus',name: 'unite-contenus',component: () => import('../views/contenus/ContenusUniteView.vue'),},

    {path: '/enseignants',name: 'enseignants',component: () => import('../views/enseignants/EnseignantsView.vue'),},
    {path: '/enseignants/:id',name: 'enseignant-detail',component: () => import('../views/enseignants/EnseignantDetailView.vue'),},
    {path: '/enseignants/:id/modifier',name: 'enseignant-modifier',component: () => import('../views/enseignants/EnseignantFormulaireView.vue'),},

    {path: '/seances/:id',name: 'seance-detail',component: () => import('../views/seances/SeanceDetailView.vue'),},

    {path: '/mes-seances',name: 'mes-seances',component: () => import('../views/mesInscriptions/MesSeancesView.vue'),},

    // début (suivi de cours, T14)
    {path: '/mes-seances/:id/contenus',name: 'mes-contenus-seance',component: () => import('../views/mesInscriptions/ContenusSeanceView.vue'),},
    {path: '/seances/:id/presences',name: 'presences-seance',component: () => import('../views/seances/PresencesSeanceView.vue'),},
    {path: '/admin/telechargements',name: 'telechargements',component: () => import('../views/admin/TelechargementsView.vue'),},
      //début (essai gratuit, public)
    { path: '/essai', name: 'essai', component: () => import('../views/essai/EssaiAccueilView.vue') },
    { path: '/essai/niveau', name: 'essai-niveau', component: () => import('../views/essai/EssaiNiveauView.vue') },
    { path: '/essai/parcours/:code', name: 'essai-parcours', component: () => import('../views/essai/EssaiParcoursView.vue') },

    { path: '/seances/:id/exercices', name: 'seance-exercices', component: () => import('../views/exercices/ConsignesSeanceView.vue') },
    { path: '/mes-exercices', name: 'mes-exercices', component: () => import('../views/exercices/MesExercicesView.vue') },
    { path: '/exercices/a-valider', name: 'exercices-a-valider', component: () => import('../views/exercices/ValidationExercicesView.vue') },

    { path: '/inscriptions-seances', name: 'inscriptions-seances', component: () => import('../views/inscriptions/InscriptionsSeancesView.vue') },
    { path: '/admin/soldes', name: 'admin-soldes', component: () => import('../views/admin/SoldesView.vue') },

    { path: '/admin/journal', name: 'admin-journal', component: () => import('../views/admin/JournalView.vue') },

    { path: '/admin/tarifs', component: () => import('../views/admin/TarifsView.vue') },
    { path: '/admin/paiements', component: () => import('../views/admin/PaiementsView.vue') },

    { path: '/notifications', component: () => import('../views/NotificationsView.vue') },

    { path: '/admin/parametres', component: () => import('../views/admin/ParametresView.vue') },

    { path: '/admin/statistiques', component: () => import('../views/admin/StatistiquesView.vue') },

    { path: '/mes-seances/:id/quiz', component: () => import('../views/apprenants/QuizSeanceView.vue') },

  ],
})

export default router
