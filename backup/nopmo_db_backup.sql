--
-- PostgreSQL database dump
--

\restrict wGYjIRzmosC2a2PcofsvIp7lZcTB2JnzsVQpZhcFJRUs4bmmaJLl8UC1jnf10ms

-- Dumped from database version 16.14
-- Dumped by pg_dump version 16.14

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: blacklist_domains; Type: TABLE; Schema: public; Owner: nopmo_user
--

CREATE TABLE public.blacklist_domains (
    id integer NOT NULL,
    domain_name character varying(255) NOT NULL
);


ALTER TABLE public.blacklist_domains OWNER TO nopmo_user;

--
-- Name: blacklist_domains_id_seq; Type: SEQUENCE; Schema: public; Owner: nopmo_user
--

CREATE SEQUENCE public.blacklist_domains_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.blacklist_domains_id_seq OWNER TO nopmo_user;

--
-- Name: blacklist_domains_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: nopmo_user
--

ALTER SEQUENCE public.blacklist_domains_id_seq OWNED BY public.blacklist_domains.id;


--
-- Name: relapse_logs; Type: TABLE; Schema: public; Owner: nopmo_user
--

CREATE TABLE public.relapse_logs (
    id integer NOT NULL,
    user_id integer NOT NULL,
    relapse_date timestamp without time zone NOT NULL,
    streak_days integer NOT NULL
);


ALTER TABLE public.relapse_logs OWNER TO nopmo_user;

--
-- Name: relapse_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: nopmo_user
--

CREATE SEQUENCE public.relapse_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.relapse_logs_id_seq OWNER TO nopmo_user;

--
-- Name: relapse_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: nopmo_user
--

ALTER SEQUENCE public.relapse_logs_id_seq OWNED BY public.relapse_logs.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: nopmo_user
--

CREATE TABLE public.users (
    id integer NOT NULL,
    email character varying(120) NOT NULL,
    password_hash character varying(128) NOT NULL,
    start_date timestamp without time zone NOT NULL,
    longest_streak integer
);


ALTER TABLE public.users OWNER TO nopmo_user;

--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: nopmo_user
--

CREATE SEQUENCE public.users_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.users_id_seq OWNER TO nopmo_user;

--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: nopmo_user
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: blacklist_domains id; Type: DEFAULT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.blacklist_domains ALTER COLUMN id SET DEFAULT nextval('public.blacklist_domains_id_seq'::regclass);


--
-- Name: relapse_logs id; Type: DEFAULT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.relapse_logs ALTER COLUMN id SET DEFAULT nextval('public.relapse_logs_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Data for Name: blacklist_domains; Type: TABLE DATA; Schema: public; Owner: nopmo_user
--

COPY public.blacklist_domains (id, domain_name) FROM stdin;
1	pornhub.com
2	nhentai.net
3	xvideos.com
4	nekopoi.care
\.


--
-- Data for Name: relapse_logs; Type: TABLE DATA; Schema: public; Owner: nopmo_user
--

COPY public.relapse_logs (id, user_id, relapse_date, streak_days) FROM stdin;
1	1	2026-05-27 03:38:59.532056	0
2	1	2026-05-27 03:40:41.108386	0
3	1	2026-05-27 03:40:55.684177	0
4	2	2026-06-01 06:33:32.516553	7
5	2	2026-06-01 06:34:36.267533	7
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: nopmo_user
--

COPY public.users (id, email, password_hash, start_date, longest_streak) FROM stdin;
1	NoPMO@gmail.com	$2b$12$Y53vgEOeirn.sIrOIR6en.E3wlpNqJ9EIMjmj/AmZWsMOWKJ1zJSe	2026-05-27 03:40:55.684177	0
2	NoPMO2@gmail.com	$2b$12$XqAVk6EL0sgMlIFF7DcjZuyTtzpMgEx7xCyBC4DN8j3/RXX5kbIzO	2026-06-01 06:34:36.267533	7
\.


--
-- Name: blacklist_domains_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nopmo_user
--

SELECT pg_catalog.setval('public.blacklist_domains_id_seq', 4, true);


--
-- Name: relapse_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nopmo_user
--

SELECT pg_catalog.setval('public.relapse_logs_id_seq', 5, true);


--
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nopmo_user
--

SELECT pg_catalog.setval('public.users_id_seq', 2, true);


--
-- Name: blacklist_domains blacklist_domains_domain_name_key; Type: CONSTRAINT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.blacklist_domains
    ADD CONSTRAINT blacklist_domains_domain_name_key UNIQUE (domain_name);


--
-- Name: blacklist_domains blacklist_domains_pkey; Type: CONSTRAINT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.blacklist_domains
    ADD CONSTRAINT blacklist_domains_pkey PRIMARY KEY (id);


--
-- Name: relapse_logs relapse_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.relapse_logs
    ADD CONSTRAINT relapse_logs_pkey PRIMARY KEY (id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: relapse_logs relapse_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nopmo_user
--

ALTER TABLE ONLY public.relapse_logs
    ADD CONSTRAINT relapse_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- PostgreSQL database dump complete
--

\unrestrict wGYjIRzmosC2a2PcofsvIp7lZcTB2JnzsVQpZhcFJRUs4bmmaJLl8UC1jnf10ms

