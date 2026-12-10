# Contrat MQTT SensorHub

Gabarit que j'ai pris : `sensorhub/{id}/{type}`

Pour toutes les mesures d'un coup : `sensorhub/+/telemetry`

Pas de salon/cave dans le topic, sinon si je bouge le capteur ça casse. L'id est deja dans le topic donc je le remets pas dans le json.

| Topic | Sens | QoS | Retenu | Exemple de payload |
|---|---|---|---|---|
| `sensorhub/{id}/telemetry` | objet → app | 0 | non | `{"v":1,"ts":"2026-12-09T13:51:00Z","temperature":21.5,"humidity":45}` |
| `sensorhub/{id}/status` | objet → app | 1 | oui | `online` |
| `sensorhub/{id}/cmd` | app → objet | 1 | non | `{"v":1,"periode_s":5}` |
| `sensorhub/{id}/ack` | objet → app | 1 | non | `{"v":1,"ts":"2026-12-09T13:51:02Z","periode_s":5}` |

Temp en °C, humidite en %. Le `ts` c'est ISO avec un Z a la fin (UTC). `v` c'est au cas ou on change le format plus tard.

## Pourquoi ces QoS / retenu

telemetry qos 0 pas retenu : on envoie toutes les 5s, si j'en perds une c'est pas grave. Si je retiens, un gars qui s'abonne recupere une vieille mesure.

status qos 1 et retenu : faut savoir qui est en ligne des qu'on ouvre le sub, sans attendre que les 3 capteurs reparlent.

cmd qos 1 pas retenu : je veux que la commande arrive. Si je retiens, un capteur qui reconnecte se retaperait un vieux ordre.

ack qos 1 pas retenu : c'est juste "ok j'ai pris la commande", c'est pas un etat.

J'utilise pas le meme topic dans les 2 sens.

## Verif retenu + testament

Term 1 :

```
docker exec -it mosquitto mosquitto_sub -t 'sensorhub/+/status' -v
```

Term 2 :

```
docker exec -it mosquitto mosquitto_pub -t sensorhub/thermo-01/status -m online -q 1 -r
docker exec -it mosquitto mosquitto_pub -i thermo-01 -t sensorhub/thermo-01/telemetry -l --will-topic sensorhub/thermo-01/status --will-payload offline --will-qos 1 --will-retain
```

Sans le `-r` le 2e sub voit rien.

Pour simuler une panne :

```
docker exec mosquitto pkill -9 -f thermo-01
```

La on recoit `offline`. Si je ferme proprement (Ctrl+C / Ctrl+D) le testament part pas, faut que le capteur envoie offline lui meme.
