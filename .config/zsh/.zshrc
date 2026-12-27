# Starship draws the prompt, so no Oh My ZSH theme
ZSH_THEME=""

# Update Oh My ZSH every 7 days, without asking
zstyle ':omz:update' mode auto
zstyle ':omz:update' frequency 7

# History
HIST_STAMPS='yyyy-mm-dd'
HISTSIZE=50000
SAVEHIST=10000
setopt appendhistory

# Use XDG dirs for completion and history files
[ -d "$XDG_STATE_HOME"/zsh ] || mkdir -p "$XDG_STATE_HOME"/zsh
HISTFILE="$XDG_STATE_HOME"/zsh/history
[ -d "$XDG_CACHE_HOME"/zsh ] || mkdir -p "$XDG_CACHE_HOME"/zsh
zstyle ':completion:*' cache-path "$XDG_CACHE_HOME"/zsh/zcompcache

# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
plugins=(
	git
	archlinux
	zsh-autosuggestions
	zsh-syntax-highlighting
	zsh-autocomplete
	aliases
	alias-finder
	catimg
	emoji
	fzf
	kitty
	sudo
	tldr
	themes
)

source $ZSH/oh-my-zsh.sh

# Starship
export STARSHIP_CONFIG="$HOME/.config/starship.toml"
eval "$(starship init zsh)"

# Point out an alias when a command has one
zstyle ':omz:plugins:alias-finder' autoload yes
zstyle ':omz:plugins:alias-finder' longer yes
zstyle ':omz:plugins:alias-finder' exact yes
zstyle ':omz:plugins:alias-finder' cheaper yes

# Pokemon fastfetch
# pokemon-colorscripts --no-title -rn arceus,articuno,azelf,celebi,cobalion,cresselia,darkrai,deoxys,dialga,diancie,entei,giratina,groudon,heatran,ho-oh,hoopa,jirachi,keldeo,kyogre,kyurem,landorus,latias,latios,lugia,manaphy,marshadow,meloetta,mew,mewtwo,moltres,mesprit,necrozma,palkia,phione,raikou,rayquaza,regice,regigigas,regirock,registeel,reshiram,shaymin,solgaleo,suicune,terrakion,thundurus,tornadus,uxie,victini,virizion,volcanion,xerneas,yveltal,zapdos,zekrom,zeraora,zygarde,snorlax,ditto,pikachu,charizard,drampa | fastfetch -c $HOME/.config/fastfetch/config-pokemon.jsonc --logo-type file-raw --logo-height 2 --logo-width 1 --logo -
