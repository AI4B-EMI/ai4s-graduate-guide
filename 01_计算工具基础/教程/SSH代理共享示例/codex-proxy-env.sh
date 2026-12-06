# 教学配置：与学习笔记的远端入口一致；在远端 Linux 加载。
export http_proxy=http://127.0.0.1:17890
export https_proxy=http://127.0.0.1:17890
export HTTP_PROXY="$http_proxy"
export HTTPS_PROXY="$https_proxy"
export no_proxy=localhost,127.0.0.1,::1
export NO_PROXY="$no_proxy"
# 仅当本机 7890 支持 SOCKS 时再启用以下两行：
# export all_proxy=socks5h://127.0.0.1:17890
# export ALL_PROXY="$all_proxy"
