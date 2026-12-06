# curseforge-flake

CurseForge 公式の Linux 向け `.deb` を NixOS 用にパッケージ化する flake です。対応アーキテクチャは `x86_64-linux` です。

## 起動

このリポジトリのディレクトリで実行します。flake 内の Nixpkgs 設定で、プロプライエタリな CurseForge パッケージの利用を許可しています。

```sh
nix run "path:$PWD"
```

`nix build` で成果物を作る場合も、`nix build "path:$PWD"` を使えます。

## NixOS のシステム構成に追加

自分の flake の入力に以下を追加します。ローカルのクローンを使う場合は `path:/path/to/curseforge-flake` を指定します。

```nix
inputs.curseforge.url = "tarball+https://codeload.github.com/erialsan/curseforge-flake/tar.gz/refs/heads/main";
```

`nixosSystem` の `modules` に以下を追加します。ここでは `outputs` の引数で `curseforge` を受け取っています。

```nix
curseforge.nixosModules.default
```

モジュールは CurseForge と `xdg-open` をシステムに導入し、`cfauth://` の既定のハンドラーを設定します。システムを再構築したら、アプリメニューまたは `curseforge` コマンドから起動できます。

モジュールは、システムの Mesa と glibc に合わせるため、NixOS の `pkgs` で CurseForge を組み立てます。プロプライエタリパッケージの利用を制限している場合は、既存の許可条件に `curseforge` を追加してください。許可条件がまだない場合の設定例です。

```nix
{ lib, ... }: {
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "curseforge";
}
```

`nix run` や `nix profile install` で使う単体パッケージは、ホストの Mesa とパッケージの glibc が食い違う環境でも起動できるよう、GPU アクセラレーションを無効にしています。ハードウェアアクセラレーションを使う場合は、上の NixOS モジュールで導入してください。

## ブラウザ経由でログイン

ブラウザから `cfauth://` を受け取るには、デスクトップ環境から `curseforge.desktop` が見える必要があります。システム構成に追加するか、ユーザーのプロファイルにインストールしてください。`nix run` だけではデスクトップエントリがインストールされません。

```sh
nix profile install tarball+https://codeload.github.com/erialsan/curseforge-flake/tar.gz/refs/heads/main
xdg-mime default curseforge.desktop x-scheme-handler/cfauth
xdg-mime query default x-scheme-handler/cfauth
```

最後のコマンドが `curseforge.desktop` を返したら、`nix run` で起動した CurseForge でもブラウザからのログインを試せます。ログイン中は CurseForge を開いたままにしてください。

プロファイルにインストールしてもブラウザからアプリを開けない場合は、ユーザーのデスクトップエントリ用ディレクトリに直接登録できます。この方法でも起動には `nix run` を使えます。

```sh
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
mkdir -p "$data_dir/applications" "$data_dir/curseforge"
nix build --refresh tarball+https://codeload.github.com/erialsan/curseforge-flake/tar.gz/refs/heads/main --out-link "$data_dir/curseforge/package" &&
  ln -sfn "$data_dir/curseforge/package/share/applications/curseforge.desktop" "$data_dir/applications/curseforge.desktop" &&
  nix shell nixpkgs#desktop-file-utils -c update-desktop-database "$data_dir/applications" &&
  xdg-mime default curseforge.desktop x-scheme-handler/cfauth
```

Vivaldi の「開くアプリを選択」で候補が空の場合は、`nix shell nixpkgs#glib.bin -c gio mime x-scheme-handler/cfauth` で登録済みアプリに `curseforge.desktop` が表示されるか確認してください。デスクトップキャッシュの更新により、ユーザーディレクトリに置いたランチャーがアプリ選択画面の候補にも出るようになります。

同じブラウザセッションで開けない場合は、ブラウザを再起動してからログインをやり直してください。パッケージを更新したときは上のコマンドを再実行すると、登録先も更新できます。

Vivaldi で認証後に自動で戻らない場合は、認証完了ページの **Open App** または **Continue With App** をクリックし、外部アプリを開く確認が出たら許可してください。CurseForge を開いた状態で `xdg-open 'cfauth://login'` を実行すると、ブラウザを経由せずに URI の受け渡しを確認できます。このテスト URL には認証情報が入っていないため、ログインは完了しません。実際の認証 URL にはトークンが含まれます。

## 最新版に更新

Nix があれば更新できます。`curl` と `dpkg-deb` は開発シェルが用意します。

```sh
nix develop "path:$PWD" -c ./scripts/update.sh
nix build "path:$PWD"
```

更新スクリプトは[公式の最新版 URL](https://curseforge.overwolf.com/downloads/curseforge-latest-linux.deb) から取得し、バージョンと SHA-256 を `source.json` に記録します。配布元が同じ URL のファイルを差し替えると、旧版が Nix ストアにない環境ではハッシュ検証に失敗します。その場合は更新スクリプトを再実行してください。
