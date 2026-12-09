# Contrat MQTT SensorHub

Gabarit : `sensorhub/{id}/{type}`

Un seul abonnement pour toutes les mesures : `sensorhub/+/telemetry`

Le lieu n'est pas dans le topic (il peut changer). L'identifiant n'est pas répété dans le payload.

| Topic | Sens | QoS | Retenu | Exemple de payload |
|---|---|---|---|---|
| `sensorhub/{id}/telemetry` | objet → app | 0 | non | `{"v":1,"ts":"2026-12-09T13:51:00Z","temperature":21.5,"humidity":45}` |
| `sensorhub/{id}/status` | objet → app | 1 | oui | `online` |
| `sensorhub/{id}/cmd` | app → objet | 1 | non | `{"v":1,"periode_s":5}` |
| `sensorhub/{id}/ack` | objet → app | 1 | non | `{"v":1,"ts":"2026-12-09T13:51:02Z","periode_s":5}` |

Unités : température en °C, humidité en %. `ts` en ISO 8601 UTC (Z). `v` = version du contrat.

## Justifications

- telemetry QoS 0, pas retenu : une mesure fréquente, la suivante arrive vite ; retenir noierait l'abonné avec une vieille valeur.
- status QoS 1, retenu : l'app doit connaître le dernier état dès l'abonnement, sans attendre que tous les capteurs publient.
- cmd QoS 1, pas retenu : une commande doit arriver au moins une fois ; retenir rejouerait un vieux réglage à un objet qui se reconnecte.
- ack QoS 1, pas retenu : accusé ponctuel, pas un état.

Un même topic n'est jamais utilisé dans les deux sens.

## Vérification statut retenu et testament

Terminal 1 :

```
docker exec -it mosquitto mosquitto_sub -t 'sensorhub/+/status' -v
```

Terminal 2, publier puis rester connecté :

```
docker exec -it mosquitto mosquitto_pub -t sensorhub/thermo-01/status -m online -q 1 -r
docker exec -it mosquitto mosquitto_pub -i thermo-01 -t sensorhub/thermo-01/telemetry -l --will-topic sensorhub/thermo-01/status --will-payload offline --will-qos 1 --will-retain
```

Sans `-r` sur le `online`, un abonné qui arrive après ne voit pas le statut.

Couper sans prévenir (terminal 3) :

```
docker exec mosquitto pkill -9 -f thermo-01
```

L'abonné reçoit `offline`. Ctrl+D / fermeture propre : le testament ne part pas, l'objet doit publier `offline` lui-même.
