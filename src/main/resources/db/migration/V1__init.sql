-- DB는 UTC, 화면에서는 KST 시간으로 고정해서 보여주기

-- =========================
-- calendars
-- =========================
CREATE TABLE calendars (
                           id          uuid         NOT NULL,
                           name        varchar(255) NOT NULL,
                           description varchar(255),
                           color       varchar(255) NOT NULL,
                           is_archived boolean      NOT NULL DEFAULT false,
                           created_at  timestamptz  NOT NULL,
                           updated_at  timestamptz  NOT NULL,
                           deleted_at  timestamptz,
                           CONSTRAINT pk_calendars PRIMARY KEY (id)
);

-- =========================
-- users
-- =========================
CREATE TABLE users (
                       id                  uuid         NOT NULL,
                       email               varchar(255),
                       password_hash       varchar(255),
                       auth_provider       varchar(255),
                       provider_user_id    varchar(255),
                       display_name        varchar(255) NOT NULL,
                       profile_image_url   varchar(255),
                       phone               varchar(20)  NOT NULL,
                       notify_push_enabled boolean      DEFAULT true,
                       status              varchar(255) NOT NULL DEFAULT 'ACTIVE', -- ACTIVE / SUSPENDED(정지) / WITHDRAWN(탈퇴)
                       last_login_at       timestamptz,
                       created_at          timestamptz  NOT NULL,
                       updated_at          timestamptz  NOT NULL,
                       deleted_at          timestamptz,
                       CONSTRAINT pk_users PRIMARY KEY (id),
                       CONSTRAINT uq_users_email UNIQUE (email),
                       CONSTRAINT uq_users_auth_provider_provider_user_id UNIQUE (auth_provider, provider_user_id)
);


-- =========================
-- members
-- =========================
CREATE TABLE members (
                         id                           uuid         NOT NULL,
                         calendar_id                  uuid         NOT NULL,
                         user_id                      uuid         NOT NULL,
                         role                         varchar(255) NOT NULL, -- OWNER / PARTNER
                         status                       varchar(255) NOT NULL, -- INVITED / ACTIVE / LEFT(탈퇴) / DECLINED(거절)
                         joined_at                    timestamptz,
                         left_at                      timestamptz,
                         notify_deadline_d3_enabled   boolean      DEFAULT true,
                         notify_deadline_dday_enabled boolean      DEFAULT true,
                         notify_overdue_enabled       boolean      DEFAULT false,
                         created_at                   timestamptz  NOT NULL,
                         updated_at                   timestamptz  NOT NULL,
                         CONSTRAINT pk_members PRIMARY KEY (id),
                         CONSTRAINT uq_members_calendar_id_user_id UNIQUE (calendar_id, user_id),
                         CONSTRAINT fk_members_user_id FOREIGN KEY (user_id) REFERENCES users (id),
                         CONSTRAINT fk_members_calendar_id FOREIGN KEY (calendar_id) REFERENCES calendars (id)
);

CREATE INDEX idx_members_user_id_status
    ON members (user_id, status);

CREATE INDEX idx_members_calendar_id_status
    ON members (calendar_id, status);


-- =========================
-- experiences
-- =========================
CREATE TABLE experiences (
                             id                   uuid         NOT NULL,
                             calendar_id          uuid         NOT NULL,
                             title                varchar(255) NOT NULL,
                             review_platform      varchar(255) NOT NULL,                -- NAVER_BLOG / INSTAGRAM / YOUTUBE_LONG / YOUTUBE_SHORT / CLIP
                             recruitment_site     varchar(255),                         -- 리뷰노트 등
                             recruitment_post_url text,
                             benefit_type         varchar(255) DEFAULT 'AMOUNT',        -- AMOUNT / MENU
                             benefit_amount       integer,                              -- benefit_type = AMOUNT 일 때
                             benefit_menu         text,                                 -- benefit_type = MENU 일 때
                             review_status        varchar(255) NOT NULL DEFAULT 'NONE',  -- NONE / IN_PROGRESS / COMPLETED
                             review_url           varchar(255),
                             is_hidden            boolean      NOT NULL DEFAULT false,  -- 필요한지는 다시 생각해보기
                             review_deadline_at   timestamptz,
                             completed_at         timestamptz,
                             visited_at           timestamptz,
                             place_name           varchar(255),                         -- 제목과 중복으로 생각해도 될 것 같음
                             place_address        varchar(255),
                             place_lat            numeric(9,6),                         -- 위도
                             place_lng            numeric(9,6),                         -- 경도
                             created_by_member_id uuid         NOT NULL,
                             created_at           timestamptz  NOT NULL,
                             updated_at           timestamptz  NOT NULL,
                             deleted_at           timestamptz,
                             CONSTRAINT pk_experiences PRIMARY KEY (id),
                             CONSTRAINT fk_experiences_calendar_id
                                 FOREIGN KEY (calendar_id) REFERENCES calendars (id),
                             CONSTRAINT fk_experiences_created_by_member_id
                                 FOREIGN KEY (created_by_member_id) REFERENCES members (id)
);

CREATE INDEX idx_experiences_alive_calendar_id
    ON experiences (calendar_id)
    WHERE deleted_at IS NULL;

CREATE INDEX idx_experiences_alive_calendar_id_review_status
    ON experiences (calendar_id, review_status)
    WHERE deleted_at IS NULL;

CREATE INDEX idx_experiences_alive_calendar_id_visited_at
    ON experiences (calendar_id, visited_at)
    WHERE deleted_at IS NULL;


-- =========================
-- events
-- =========================
CREATE TABLE events (
                        id                   uuid         NOT NULL,
                        calendar_id          uuid         NOT NULL,
                        experience_id        uuid         NOT NULL,
                        type                 varchar(255) NOT NULL,               -- VISIT / DEADLINE
                        status               varchar(255) NOT NULL DEFAULT 'HOLD', -- HOLD / CONFIRMED / CANCELED
                        hold_type            varchar(255),                        -- HARD / SOFT, status = HOLD인 경우
                        is_all_day           boolean      NOT NULL DEFAULT false,
                        start_at             timestamptz  NOT NULL,
                        end_at               timestamptz  NOT NULL,               -- is_all_day=true 인 경우 00:00:00 ~ 23:59:59
                        created_by_member_id uuid         NOT NULL,
                        created_at           timestamptz  NOT NULL,
                        updated_at           timestamptz  NOT NULL,
                        deleted_at           timestamptz,
                        CONSTRAINT pk_events PRIMARY KEY (id),
                        CONSTRAINT fk_events_calendar_id
                            FOREIGN KEY (calendar_id) REFERENCES calendars (id),
                        CONSTRAINT fk_events_experience_id
                            FOREIGN KEY (experience_id) REFERENCES experiences (id),
                        CONSTRAINT fk_events_created_by_member_id
                            FOREIGN KEY (created_by_member_id) REFERENCES members (id)
);

CREATE INDEX idx_events_alive_calendar_id_start_at_end_at
    ON events (calendar_id, start_at, end_at)
    WHERE deleted_at IS NULL;


-- =========================
-- experience_companions
-- =========================
CREATE TABLE experience_companions (
                                       id            uuid         NOT NULL,
                                       experience_id uuid         NOT NULL,
                                       name          varchar(255) NOT NULL,
                                       created_at    timestamptz  NOT NULL,
                                       updated_at    timestamptz  NOT NULL,
                                       CONSTRAINT pk_experience_companions PRIMARY KEY (id),
                                       CONSTRAINT fk_experience_companions_experience_id
                                           FOREIGN KEY (experience_id) REFERENCES experiences (id) ON DELETE CASCADE
);


-- =========================
-- experience_participants
-- =========================
CREATE TABLE experience_participants (
                                         id            uuid         NOT NULL,
                                         experience_id uuid         NOT NULL,
                                         user_id       uuid         NOT NULL,
                                         role          varchar(255) NOT NULL, -- OWNER / PARTICIPANT / VIEWER
                                         status        varchar(255) NOT NULL, -- INVITED / ACCEPTED / LEFT / DECLINED
                                         created_at    timestamptz  NOT NULL,
                                         updated_at    timestamptz  NOT NULL,
                                         CONSTRAINT pk_experience_participants PRIMARY KEY (id),
                                         CONSTRAINT uq_experience_participants_experience_id_user_id
                                             UNIQUE (experience_id, user_id),
                                         CONSTRAINT fk_experience_participants_experience_id
                                             FOREIGN KEY (experience_id) REFERENCES experiences (id),
                                         CONSTRAINT fk_experience_participants_user_id
                                             FOREIGN KEY (user_id) REFERENCES users (id)
);

CREATE INDEX idx_experience_participants_user_id_status
    ON experience_participants (user_id, status);


-- =========================
-- experience_share_links
-- =========================
CREATE TABLE experience_share_links (
                                        id                   uuid         NOT NULL,
                                        experience_id        uuid         NOT NULL,
                                        token                varchar(255) NOT NULL,
                                        expires_at           timestamptz,
                                        created_by_member_id uuid         NOT NULL,
                                        created_at           timestamptz  NOT NULL,
                                        updated_at           timestamptz  NOT NULL,
                                        CONSTRAINT pk_experience_share_links PRIMARY KEY (id),
                                        CONSTRAINT uq_experience_share_links_token UNIQUE (token),
                                        CONSTRAINT fk_experience_share_links_experience_id
                                            FOREIGN KEY (experience_id) REFERENCES experiences (id) ON DELETE CASCADE,
                                        CONSTRAINT fk_experience_share_links_created_by_member_id
                                            FOREIGN KEY (created_by_member_id) REFERENCES members (id)
);

CREATE INDEX idx_experience_share_links_experience_id
    ON experience_share_links (experience_id);

CREATE INDEX idx_experience_share_links_expires_at
    ON experience_share_links (expires_at);


-- =========================
-- memos
-- =========================
CREATE TABLE memos (
                       id                   uuid        NOT NULL,
                       experience_id        uuid        NOT NULL,
                       content              text        NOT NULL,
                       updated_by_member_id uuid        NOT NULL,
                       created_at           timestamptz NOT NULL,
                       updated_at           timestamptz NOT NULL,
                       CONSTRAINT pk_memos PRIMARY KEY (id),
                       CONSTRAINT uq_memos_experience_id UNIQUE (experience_id),
                       CONSTRAINT fk_memos_experience_id
                           FOREIGN KEY (experience_id) REFERENCES experiences (id),
                       CONSTRAINT fk_memos_updated_by_member_id
                           FOREIGN KEY (updated_by_member_id) REFERENCES members (id)
);


-- =========================
-- memo_snapshots
-- =========================
CREATE TABLE memo_snapshots (
                                id                   uuid        NOT NULL,
                                memo_id              uuid        NOT NULL,
                                content              text        NOT NULL,
                                created_by_member_id uuid        NOT NULL,
                                created_at           timestamptz NOT NULL,
                                updated_at           timestamptz NOT NULL,
                                CONSTRAINT pk_memo_snapshots PRIMARY KEY (id),
                                CONSTRAINT fk_memo_snapshots_memo_id
                                    FOREIGN KEY (memo_id) REFERENCES memos (id) ON DELETE CASCADE,
                                CONSTRAINT fk_memo_snapshots_created_by_member_id
                                    FOREIGN KEY (created_by_member_id) REFERENCES members (id)
);

CREATE INDEX idx_memo_snapshots_memo_id_created_at
    ON memo_snapshots (memo_id, created_at);


-- =========================
-- photos
-- =========================
CREATE TABLE photos (
                        id                     uuid         NOT NULL,
                        experience_id          uuid         NOT NULL,
                        uploader_member_id     uuid         NOT NULL,
                        storage_key            varchar(255) NOT NULL, -- 스토리지 내부 오브젝트 키
                        is_selected_for_review boolean      DEFAULT false,
                        created_at             timestamptz  NOT NULL,
                        updated_at             timestamptz  NOT NULL,
                        deleted_at             timestamptz,
                        CONSTRAINT pk_photos PRIMARY KEY (id),
                        CONSTRAINT uq_storage_key UNIQUE (storage_key),
                        CONSTRAINT fk_photos_experience_id
                            FOREIGN KEY (experience_id) REFERENCES experiences (id),
                        CONSTRAINT fk_photos_uploader_member_id
                            FOREIGN KEY (uploader_member_id) REFERENCES members (id)
);

CREATE INDEX idx_photos_alive_experience_id_created_at
    ON photos (experience_id, created_at)
    WHERE deleted_at IS NULL;

CREATE INDEX idx_photos_alive_experience_id_is_selected_for_review
    ON photos (experience_id, is_selected_for_review)
    WHERE deleted_at IS NULL;