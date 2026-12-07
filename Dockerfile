# 서버 배포용 이미지.
# 1단계: React(Vite) 빌드  2단계: nginx에 빌드 결과(dist)와 설정 템플릿만 담는다.
# 로컬 개발은 pnpm dev(vite 개발 서버)를 쓴다.

FROM node:22.23.5-alpine AS build
WORKDIR /app
# package.json의 packageManager(pnpm 버전)를 그대로 쓴다
RUN corepack enable
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile
COPY . .
# 결제(Toss) 클라이언트 키. 브라우저에 그대로 내려가는 공개용 키라 빌드 인자로 받는다 (비밀키 아님)
ARG VITE_TOSS_CLIENT_KEY=""
ENV VITE_TOSS_CLIENT_KEY=$VITE_TOSS_CLIENT_KEY
# API(/api)와 웹소켓(/ws)은 같은 도메인으로 호출하므로 VITE_API_BASE_URL, VITE_WS_URL은 넣지 않는다
RUN pnpm build

FROM nginx:1.27-alpine
# 관리자용 server가 받는 주소의 기본값. 값이 없으면 설정에 ${ADMIN_LISTEN}이 그대로 남아 nginx가 시작하지 못한다.
# 127.0.0.1은 이 VM 자신만 닿을 수 있는 주소다 (서버 compose에 값을 따로 넣지 않아도 안전한 쪽으로 동작).
ENV ADMIN_LISTEN=127.0.0.1:8081
COPY nginx/templates /etc/nginx/templates
COPY --from=build /app/dist /usr/share/nginx/html
