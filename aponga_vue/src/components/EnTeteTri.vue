<script setup>
defineProps({
  libelle: { type: String, required: true },
  cle: { type: String, required: true },
  tri: { type: Object, required: true },
})
const emit = defineEmits(['trier'])
</script>

<template>
  <th class="tri" @click="emit('trier', cle)">
    {{ libelle }}
    <span v-if="tri.cle === cle" class="fleche">{{ tri.sens === 'asc' ? '▲' : '▼' }}</span>
  </th>
</template>

<style scoped>
.tri { cursor: pointer; user-select: none; white-space: nowrap; }
.fleche { font-size: 0.7rem; margin-left: 4px; }
</style>
