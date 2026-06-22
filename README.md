# Git Spill
A simple and fast achievement generator based on your git logs

This is a simple and lightweight program written in Zig 0.16.0 to kinda.. "spill the tea" about contributors in your repository.

---

![ScreenShot](screenshot.png)

## Currently available achievements:
- MVP             == Author with most commits
- Vampire         == Author with most late night commits
- Weekend Warrior == Author with most commits on Weekends
- Novelist        == Author with longest commit message. [I think I should make calculate average in next release]

## Installation

I will make the binary available soon :p


[Build From Source]
```sh
git clone https://codeberg.org/chish/git-spill.git
cd git-spill
zig build -Doptimize=ReleaseSafe
```
this will create a binary file in ./zig-out/bin/ named `git-spill`

## Usage
Make the binary executable just in case
```
chmod +x ./path/to/bin/git-spill
```
now you can just cd into any of your repositories and
```sh
./path/to/bin/git-spill
```
will work :D


## Example Output 
From this same repo:
```

 REPO AWARDS
──────────────────────────────────────────────────
  MVP             : Chinmay Shet (11 commits)
  Vampire         : Chinmay Shet (4 late-night commits)
  Weekend Warrior : Chinmay Shet (7 weekend commits)
  Novelist        : Chinmay Shet (370 chars longest message)


```

## License
MIT my beloved <3
