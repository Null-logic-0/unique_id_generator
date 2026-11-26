# Distributed Unique ID Generator

A small Ruby learning project that compares four ways to create unique IDs when many machines create data at the same
time.

Only the Ruby standard library is used (plus Minitest for tests).

## Why do we need this?

One database can use auto-increment: 1, 2, 3, ...
But with **two or more databases**, each one counts from 1 on its own, so both create ID `1`. That is a collision.
Each algorithm below solves this problem in a different way.

## Run it

```bash
bin/id_generator multi_master    # demo 1
bin/id_generator uuid            # demo 2
bin/id_generator ticket_server   # demo 3
bin/id_generator snowflake       # demo 4
bin/id_generator compare         # all four side by side + speed

bin/test                         # all tests (or: rake test)
bin/test test/snowflake_test.rb  # one test file
```

## Project structure

```text
bin/id_generator          demos, comparison and benchmark
bin/test                  test runner
lib/id_generator/         one file per algorithm
test/                     Minitest tests, one file per algorithm
```

---

## 1. Multi-master (auto-increment with step and offset)

**What it does:** Each server keeps its own counter. All servers add the same step (the number of servers), but each
starts from a different number.
With 2 servers: server A makes `1, 3, 5, ...` and server B makes `2, 4, 6, ...`.

**Why use it:** You already use a normal database and want a few servers to write at the same time without talking to
each other.

| Pros                             | Cons                                                        |
|----------------------------------|-------------------------------------------------------------|
| Very simple, built into MySQL    | Adding a server means changing the step on **every** server |
| Small 64-bit numbers             | IDs are not in time order across servers                    |
| No communication between servers | Only works well with a small, fixed number of servers       |

**Real world:** MySQL has the settings `auto_increment_increment` and `auto_increment_offset`. The MySQL docs say they
are meant for circular (source-to-source) replication.
→ [MySQL docs: auto_increment_increment / auto_increment_offset](https://dev.mysql.com/doc/refman/8.0/en/replication-options-source.html)

---

## 2. UUID (version 4, random)

**What it does:** Each machine creates a random 128-bit number, for example `9a0ecc50-ed28-4db5-b91e-02b1a797b15c`.
122 of the bits are random. The chance of two being the same is so small that it can be ignored.

**Why use it:** You want IDs with **zero setup**: no servers to configure and no coordination. Any machine, phone or
browser can create one.

| Pros                                  | Cons                                                         |
|---------------------------------------|--------------------------------------------------------------|
| No coordination at all                | 128 bits: twice as big as a 64-bit number (36 chars as text) |
| Can be created anywhere, even offline | Not sorted by time                                           |
| Built into Ruby (`SecureRandom.uuid`) | Random order makes database index inserts slower             |

**Newer option:** UUID version 7 puts a timestamp first, so IDs sort by time.

**Real world:** PostgreSQL has built-in functions `gen_random_uuid()` (version 4) and `uuidv7()` (version 7).
→ [PostgreSQL docs: UUID functions](https://www.postgresql.org/docs/current/functions-uuid.html)
→ [RFC 9562: the UUID standard](https://www.rfc-editor.org/rfc/rfc9562)

---

## 3. Ticket server

**What it does:** One central server holds one counter. Every machine asks it: "give me the next ID". A lock makes
requests wait in line, so no two get the same number.

**Why use it:** You want small numbers that go up in order, and your traffic is not huge.

| Pros                             | Cons                                                                     |
|----------------------------------|--------------------------------------------------------------------------|
| Simple numbers in order, no gaps | Every ID needs a network trip to the server                              |
| Easy to understand               | **Single point of failure**: if it goes down, no IDs can be created      |
| Small 64-bit numbers             | **Bottleneck**: one line of requests; more clients do not make it faster |

**Real world:** Flickr used MySQL ticket servers. They ran **two** of them (one gives odd numbers, one gives even
numbers), which is the multi-master trick, so one could fail without stopping everything.
→ [Flickr: Ticket Servers — Distributed Unique Primary Keys on the Cheap (2010)](https://code.flickr.net/2010/02/08/ticket-servers-distributed-unique-primary-keys-on-the-cheap/)

---

## 4. Twitter Snowflake

**What it does:** Each machine builds a 64-bit ID from three parts it already knows:

```text
| 1 bit unused | 41 bits: milliseconds since epoch | 10 bits: worker ID | 12 bits: sequence |
```

- **Timestamp**: different milliseconds give different IDs.
- **Worker ID**: different machines give different IDs (up to 1024 machines).
- **Sequence**: up to 4096 IDs in the same millisecond on the same machine.

**Why use it:** You need a very large number of IDs from many machines, and you want them small and sorted by time.

| Pros                                         | Cons                                                             |
|----------------------------------------------|------------------------------------------------------------------|
| No central server, each machine works alone  | Every machine needs its own worker ID (someone must assign them) |
| 64-bit number, fits a normal `BIGINT` column | If the clock moves backwards, the generator must stop            |
| Roughly sorted by time                       | Max 4096 IDs per millisecond per worker                          |
| Very fast                                    | 41 time bits last about 69 years                                 |

**Real world:** Twitter created Snowflake in 2010 for tweet IDs. Discord also uses the Snowflake format for its IDs,
with its own epoch (the start of 2015).
→ [Twitter: Announcing Snowflake (2010)](https://blog.x.com/engineering/en_us/a/2010/announcing-snowflake)
→ [Twitter's original Snowflake code on GitHub](https://github.com/twitter-archive/snowflake)
→ [Discord developer docs: Snowflakes](https://docs.discord.com/developers/reference)

---

## Comparison

|                 | Multi-master           | UUID v4                        | Ticket server                       | Snowflake       |
|-----------------|------------------------|--------------------------------|-------------------------------------|-----------------|
| Size            | 64 bits                | 128 bits                       | 64 bits                             | 64 bits         |
| Sorted by time? | Per server only        | No                             | Yes                                 | Yes (roughly)   |
| Coordination    | Fixed server list      | None                           | Every ID                            | Worker IDs only |
| Main risk       | Adding servers         | Size, index speed              | Bottleneck, single point of failure | Clock problems  |
| Good for        | A few database servers | Simple apps, IDs made anywhere | Small or medium traffic             | Large systems   |

Run `bin/id_generator compare` to see real IDs and speed on your machine.
Note: the ticket server looks fast there because it runs in memory. A real one also pays a network trip for every ID.

## License

MIT. See [LICENSE](LICENSE).
