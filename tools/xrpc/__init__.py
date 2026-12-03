"""xrpc: the X RPC node, the Groundwire-run service %x verifiers poll to see %x threads move.

It is to %x what an Ethereum node is to %eth-watcher: the one place that can see new posts. It holds a paid X API
token, watches every registered %x thread for new replies by the thread's author, and serves POST IDS ONLY. A
verifier fetches every post it is told about from X itself and verifies it as before, so a node can hide a post
but cannot forge one. See docs/RPC.md.
"""
VERSION = "0.1.0"
