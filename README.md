# sensorhub-mqtt

Seance 07. Broker docker `mosquitto` (dossier `sensorhub-broker` a cote).

```
docker compose up -d
```

Les scripts se lancent en Git Bash, depuis `sensorhub-mqtt/` :

```
bash simulateur/capteur.sh thermo-01
bash simulateur/capteur.sh thermo-02
bash simulateur/capteur.sh thermo-03
```

Un terminal par capteur. `mosquitto_pub -l` garde la connexion ouverte : si on relancait `mosquitto_pub` a chaque mesure, le testament partirait tout seul entre deux sleep.

```
docker exec -it mosquitto mosquitto_sub -t 'sensorhub/+/telemetry' -v
docker exec -it mosquitto mosquitto_sub -t 'sensorhub/+/status' -v
docker exec mosquitto pkill -9 -f thermo-02
bash simulateur/superviseur.sh 20
docker exec -i mosquitto mosquitto_pub -t sensorhub/thermo-01/telemetry -m '{"t":"21,5"}'
```

Ctrl+C sur un capteur = deconnexion propre, pas de testament. Faut un `pkill -9` pour voir le offline.

## Questions

**1. Pourquoi mettre le lieu de l'objet dans le payload plutôt que dans le topic ?**

Parce qu'un objet peut changer de place : on déplace le capteur du salon à la cuisine et, si le lieu est dans le topic, tous les abonnements sont à refaire. L'identifiant de l'objet, lui, reste le même, donc c'est lui qu'on met dans le topic et le lieu va dans le payload.

**2. Que reçoit le terminal 1 ? Pourquoi pas le message status ?**

Il reçoit les deux mesures, parce que son abonnement `serre/+/telemetry` accepte n'importe quel objet au niveau du `+`. Par contre il ne reçoit pas le message status : le dernier niveau du topic est `status` et pas `telemetry`, donc ça ne correspond pas au filtre.

**3. Pourquoi un objet ne doit-il jamais publier sur cmd ?**

Le topic `cmd` sert à envoyer des ordres de l'application vers l'objet. Si l'objet publiait dessus, il recevrait ses propres messages comme si c'étaient des commandes, et on ne saurait plus qui a donné l'ordre.

**4. Différence entre + et # ?**

Le `+` remplace exactement un niveau, par exemple `sensorhub/+/telemetry` pour la télémétrie de tous les objets. Le `#` prend tout ce qui suit, sur autant de niveaux qu'il y en a, par exemple `sensorhub/thermo-01/#` pour tous les messages d'un seul objet. Le `#` se met forcément à la fin.

**5. En quoi `{"t": "21,5"}` ne respecte-t-il pas le contrat, et qui doit le détecter ?**

Le broker vérifie seulement que c'est un message, il ne regarde pas le contenu. Le problème, c'est que le champ `t` n'est pas prévu dans le contrat, et que `"21,5"` est une chaîne avec une virgule au lieu d'un nombre. C'est l'application qui reçoit le message qui doit le valider et le rejeter.

**6. Pourquoi ts est-il écrit par l'objet et non par l'application ?**

Parce que l'heure qui compte, c'est celle de la mesure et pas celle de l'arrivée. Par exemple, si le wifi coupe pendant 20 minutes et que le capteur renvoie 4 mesures d'un coup quand ça revient, sans `ts` elles auraient toutes la même heure. Sur un graphique on verrait un trou puis 4 points empilés au même moment.

**7. À quoi sert le champ v ?**

Il donne la version du format du message. Si on change le format plus tard (ajout d'un champ, changement d'unité...), l'application sait quelle version elle a reçue et peut la lire correctement, même si les anciens objets ne sont pas tous mis à jour.

**8. JSON ou binaire pour des capteurs LoRaWAN facturés à l'octet ?**

Plutôt le binaire. Quand on paie à l'octet, un JSON comme `{"t": 21.5}` coûte une dizaine d'octets alors que la même valeur tient en 2 octets en binaire. Une mesure par heure, ce n'est pas énorme, mais sur des centaines de capteurs et plusieurs années la différence se voit sur la facture (et sur la batterie).

**9. Pourquoi QoS 1 impose-t-il de tolérer les doublons ?**

En QoS 1, si l'accusé de réception se perd, l'émetteur renvoie le message, donc l'objet peut le recevoir deux fois. « Régler à 20 °C » reçu deux fois donne toujours 20 °C. « Monter de 1 °C » reçu deux fois fait monter de 2 °C. C'est donc « régler à 20 °C » qui supporte les doublons.

**10. Pourquoi le statut online est-il retenu, mais pas les mesures ?**

Le statut décrit un état actuel : un abonné qui arrive plus tard doit pouvoir savoir tout de suite si l'objet est en ligne, sans attendre le prochain message. Une mesure, c'est juste une valeur à un instant donné : quand le flux est continu, la suivante arrive vite, donc ça ne sert à rien de la garder.

**11. Le testament se déclenche-t-il lors d'une déconnexion propre ?**

Non, le testament n'est envoyé que si la connexion se coupe brutalement (crash, coupure réseau, batterie vide). Si l'objet se déconnecte normalement, il doit publier lui-même `offline` (en retenu) avant de se déconnecter.

**12. Dans quel cas une température peut-elle rester en QoS 0 ?**

Quand les mesures arrivent souvent, par exemple toutes les 5 secondes : si on en perd une, la suivante arrive juste après et la valeur n'a presque pas bougé. Ça reste vrai tant qu'aucune décision importante ne dépend d'une mesure en particulier.

## Preuves

Status retenu : je me suis abonne apres, j'ai quand meme recu `online`.

![preuve 1](docs/Img1.png)

Les 3 capteurs envoient bien sur `sensorhub/+/telemetry`.

![preuve 2](docs/Img2.png)

Les 3 `online` tombent direct au sub status (messages retenus).

![preuve 3](docs/Img3.png)

Apres `pkill -9` / relance de thermo-02, le status revient `online`.

![preuve 4](docs/Img4.png)

Superviseur : alerte au-dessus de 20, et le JSON pourri est ignore sans crasher.

![preuve 5](docs/Img5.png)
