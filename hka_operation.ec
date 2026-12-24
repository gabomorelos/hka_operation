/* %W% %G% */
/***************************************************************************
 * Copyright (C) 2004-2004                                                 *
 * ACTIVANT Solutions Inc. All Rights Reserved.                            *
 * The copyright owner has not given any authority for any publication of  *
 * this work.  This work contains valuable trade secrets of ACTIVANT       *
 * Solutions Inc. and must be maintained in confidence.  Use of            *
 * this work is governed by the terms and conditions of a license          *
 * agreement with ACTIVANT Solutions Inc.                                  *
 ***************************************************************************/
/* --------------------------------------------------------------------------
        File:  hka_operation.ec
      Author:  Peter Brown (senior software lackey)

     Purpose:  Removes unused operations from lbr_operation table, and other
               associated tables.
                
     Other:  
                
     Revisions:
     04/07/2005	pjb	Removed section reporting us_uslgm_lnk row removals. COmment
   -------------------------------------------------------------------------- */

   /* Agregar un comentario*/
   
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <search.h>
#include <fcntl.h>
#include <string.h>

$include sqlca;
$include sqltypes.h;
$include locator.h;

#include <conv_def.h>
#include <lbr_tbl.h>

#define ONEK 1024
/* #define DEBUG 1 */

$BEGIN DECLARE SECTION;

char    labor_db[80];
int  	count ;
int     us_uslgm_title;
int     us_uslgm_lnk_title;
int	errorcount ;
char	stmt[1024];
char	btext1[128];
char    btext2[128];
int	projectNo;

int	c_uslgm_ser ;
int     c_publisher_num;
int     c_group_num;
int     c_operation_num;
char    c_operation_txt[33] ; /* max. length is 33, added extra for CYA */

int     d_uslgm_ser; 
int     d_publisher_num; 
int     d_group_num; 
int     d_opertail_num; 
int     d_operation_num; 
int     d_combtail_num; 
int     d_comb_num; 
int     d_suboper_num;

char	t_us_verb[51];
char	t_us_object[51];
int		g_publisher_num; 
int		g_group_num;
char	g_operation_txt[33];

int     e_ustd_ser; 
int     e_uslgm_ser; 
int     e_order; 
char    e_lbr_flag;

int	f_id;
int	f_group_num;
int	f_operation_num;
char f_description[129];

$END DECLARE SECTION;

/* lifted from viewbgh.c and modified for this application
**
*/
void showStartupOptions(void)
{
  int i = 0;
  static char *text[] = {
  "Usage:\n",
  "sd_spec <project number>\n",
  "\n"
  "Examples:\n",
  "sd_spec \n",
  (char *)0
  };

  while(text[i])
    fprintf(stderr, text[i++]);
}

void recorderror(char *s1, char *s2)
{
  fprintf(stderr, "ERRORMSG|%s\n", s1);
  fprintf(stderr, "ERRORMSG|sqlca.sqlcode: %d\n", sqlca.sqlcode);
  fprintf(stderr, "ERRORMSG|%s\n", s2);
}

void exitonerror(char *strg1, char *strg2)
{
  if (sqlca.sqlcode == 0)
    return;

  recorderror(strg1, strg2);
  exit(1);
}

int open_sql1_crs()
{
  static char *sql1[] = {
    "select a.publisher_num, a.group_num, a.operation_num, a.operation_txt ",
    "from lbr_operation a ",
    "left join lbr_oper_map_t b on a.group_num = b.group_num ",
    "and a.operation_txt = b.operation_txt ",
    "and  b.ignore_yn != '-1' ",
    "where b.group_num is null ",
    "and a.group_num < 57 ",
    "and a.group_num not in (select group_num from lbr_group ",
    "where group_txt matches '*[Oo][Bb][Ss][Oo][Ll][Ee][Tt][Ee]*' ) ", 
    "order by a.publisher_num, a.group_num, a.operation_num ; ",
    (char *)0
  } ;

  int sql1a;

  memset(stmt, 0x00, ONEK);
  for(sql1a=0; (char *)0 != sql1[sql1a]; sql1a++)
    strcat(stmt, sql1[sql1a]);

  $ PREPARE sql1_stmt FROM :stmt ;
  exitonerror("PREPARE sql1_stmt failed", stmt);

  $ DECLARE sql1_crs CURSOR FOR sql1_stmt ;
  exitonerror("DECLARE sql1_crs failed!", stmt);

  $ OPEN sql1_crs ;
  exitonerror("OPEN sql1_crs failed!", stmt);

  return 1;
}

int fetch_sql1_crs()
{
  $ FETCH sql1_crs
    INTO :c_publisher_num, :c_group_num, :c_operation_num, :c_operation_txt;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql1_crs ;
    $ FREE sql1_crs ;
    return 0;
  }

  exitonerror("FETCH sql1_crs failed!",
              "See fetch_sql1_crs function");
  return 1;
}

int open_sql5_crs(int pub, int grp, int oper_num)
{
  static char *sql5[] = {
    "select uslgm_ser ", 
    "from us_uslgm ", 
    "where publisher_num = %d ",
    "and group_num = %d ", 
    "and operation_num = %d ", 
    "order by uslgm_ser ",
    (char *)0
  } ;

  int sql5a;
  char sql5b[80];

  memset(stmt, 0x00, ONEK);
  for(sql5a=0; (char *)0 != sql5[sql5a]; sql5a++)
  {
      if(sql5a == 2) {
        sprintf(sql5b, sql5[sql5a], pub);
        strcat(stmt, sql5b);
      } else if(sql5a == 3) {
        sprintf(sql5b, sql5[sql5a], grp);
        strcat(stmt, sql5b);
      } else if(sql5a == 4) {
        sprintf(sql5b, sql5[sql5a], oper_num);
        strcat(stmt, sql5b);
      } else {
        strcat(stmt, sql5[sql5a]);
      }
  }

  $ PREPARE sql5_stmt FROM :stmt ;
  exitonerror("PREPARE sql5_stmt failed", stmt);

  $ DECLARE sql5_crs CURSOR FOR sql5_stmt ;
  exitonerror("DECLARE sql5_crs failed!", stmt);

  $ OPEN sql5_crs ;
  exitonerror("OPEN sql5_crs failed!", stmt);

  return 1;
}

int fetch_sql5_crs()
{
  $ FETCH sql5_crs
    INTO :c_uslgm_ser ;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql5_crs ;
    $ FREE sql5_crs ;
    return 0;
  }

  exitonerror("FETCH sql5_crs failed!",
              "See fetch_sql5_crs function");
  return 1;
}

int open_sql6_crs(int uslgm_ser)
{
  static char *sql6[] = {
    "select ustd_ser, uslgm_ser, order, lbr_flag from us_uslgm_lnk ",
    "where uslgm_ser = %d ", 
    (char *)0
  } ;

  int sql6a;
  char sql6b[80];

  memset(stmt, 0x00, ONEK);
  for(sql6a=0; (char *)0 != sql6[sql6a]; sql6a++)
  {
      if(sql6a == 1) {
        sprintf(sql6b, sql6[sql6a], uslgm_ser);
        strcat(stmt, sql6b);
      } else {
        strcat(stmt, sql6[sql6a]);
      }
  }

  $ PREPARE sql6_stmt FROM :stmt ;
  exitonerror("PREPARE sql6_stmt failed", stmt);

  $ DECLARE sql6_crs CURSOR FOR sql6_stmt ;
  exitonerror("DECLARE sql6_crs failed!", stmt);

  $ OPEN sql6_crs ;
  exitonerror("OPEN sql6_crs failed!", stmt);

  return 1;
}

int fetch_sql6_crs()
{
  $ FETCH sql6_crs
    INTO :e_ustd_ser, :e_uslgm_ser, :e_order, :e_lbr_flag;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql6_crs ;
    $ FREE sql6_crs ;
    return 0;
  }

  exitonerror("FETCH sql6_crs failed!",
              "See fetch_sql6_crs function");
  return 1;
}

int open_sql7_crs(int pub, int grp, int oper_num)
{
  static char *sql7[] = {
    "select uslgm_ser, publisher_num, group_num, opertail_num, ",
    "operation_num, combtail_num, comb_num, suboper_num ",
    "from us_uslgm ", 
    "where publisher_num = %d ",
    "and group_num = %d ", 
    "and operation_num = %d ", 
    (char *)0
  } ;

  int sql7a;
  char sql7b[80];

  memset(stmt, 0x00, ONEK);
  for(sql7a=0; (char *)0 != sql7[sql7a]; sql7a++)
  {
      if(sql7a == 3) {
        sprintf(sql7b, sql7[sql7a], pub);
        strcat(stmt, sql7b);
      } else if(sql7a == 4) {
        sprintf(sql7b, sql7[sql7a], grp);
        strcat(stmt, sql7b);
      } else if(sql7a == 5) {
        sprintf(sql7b, sql7[sql7a], oper_num);
        strcat(stmt, sql7b);
      } else {
        strcat(stmt, sql7[sql7a]);
      }
  }

  $ PREPARE sql7_stmt FROM :stmt ;
  exitonerror("PREPARE sql7_stmt failed", stmt);

  $ DECLARE sql7_crs CURSOR FOR sql7_stmt ;
  exitonerror("DECLARE sql7_crs failed!", stmt);

  $ OPEN sql7_crs ;
  exitonerror("OPEN sql7_crs failed!", stmt);

  return 1;
}

int fetch_sql7_crs()
{
  $ FETCH sql7_crs
    INTO :d_uslgm_ser, :d_publisher_num, :d_group_num, :d_opertail_num, 
         :d_operation_num, :d_combtail_num, :d_comb_num, :d_suboper_num ;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql7_crs ;
    $ FREE sql7_crs ;
    return 0;
  }

  exitonerror("FETCH sql7_crs failed!",
              "See fetch_sql7_crs function");
  return 1;
}

char *mytoken(char *text, int length)
{
  static char *lastptr;
  int	index;
  char	*c_ptr;

  if(length == 0) return((char *)0);

  if((char *)0 == text) {
    c_ptr = lastptr;
  }

  for(index=0; index <= length && ' ' <= text[index]; index++) ;

  if(text[index] < ' ') {
    text[index] = (char)0;
    index = index + 1 ;
  }
  lastptr = &text[index];
  return(&text[0]);
}

int buildtempldltbl(void)
{
  static char *ldlpath[] = {
    "/ldl.txt",
    (char *)0
  } ;

  FILE	*fpwgt;
  char	*tokenPtr;
  int	rval = 1 ;
  char	tablespath[128];
  char  fullldlpath[256];
  char	inputBuffer[256];
  char	tempbuffer[128];

  memset(tablespath, 0x00, 128);
  memset(fullldlpath, 0x00, 256);

  if((char *)0 == getenv("LOC_TABLES")) {
    fprintf(stderr, "Unable to obtain LOC_TABLES environment variable.\n");
    return(rval);  /* preset to 1 on entry */
  } else {
    strcpy(tablespath, getenv("LOC_TABLES"));
  }

  /* As of 03/30/2005, this is the path to PartExpert ldl.txt
  ** "HelpStage/USA/PartExpert" from LOC_TABLES.
  */
  strcat(fullldlpath, tablespath);
  strcat(fullldlpath, ldlpath[0]);

  if ((fpwgt = fopen(fullldlpath, "r")) < (FILE *)0) {
    fprintf(stderr, "Unable to open %s LDL text file!\n");
    return(rval);
  }

  /* Build temporary LDL modification table in labor database
  */
  $ CREATE TEMP TABLE ldlmods
    (id integer, 
	group_num integer, 
	operation_num integer,
	description char(128));

  exitonerror("CREATE TEMP TABLE ldlmods failed!", 
              "Operation Housekeeping failed! (hka_operation)");

  /* Build temporary LDL lookup table in labor database
  ** - exitonerror doesn't return if sqlcode is not null
  */
  $ CREATE TEMP TABLE ldltemp 
	(id integer, 
	group_num integer, 
	operation_num integer,
	description char(128));

  exitonerror("CREATE TEMP TABLE ldltemp failed!", 
              "Operation Housekeeping failed! (hka_operation)");

  while(0 == feof(fpwgt)) {
    tokenPtr = fgets(inputBuffer, sizeof(inputBuffer), fpwgt);
    if(tokenPtr == (char *)0)  break;

    /* extract LDL description text
    */
    tokenPtr = strtok(inputBuffer, "\t");
    if(tokenPtr == (char *)0)  return(rval);
    if(strlen(tokenPtr) > 0)  {
	  memset(f_description, 0x00, 129);
      memcpy(f_description, tokenPtr, strlen(tokenPtr));
    } else {
      fprintf(stderr, "LDL text extract failed\n");
      return(rval);
    }

    /* extract LDL id
    */
    tokenPtr = strtok((char *)0, "\t");
    if(tokenPtr == (char *)0)  return(rval);
    if(strlen(tokenPtr) > 0)  {
      f_id = atoi(tokenPtr);
    } else {
      fprintf(stderr, "LDL id extract failed\n");
      return(rval);
    }
    
    /* extract group number 
    */
    tokenPtr = strtok((char *)0, "\t");
    if(strlen(tokenPtr) > 0)  {
      f_group_num = atoi(tokenPtr);
    } else {
      fprintf(stderr, "LDL group number extract failed!\n");
      return(rval);
    }
   
    /* extract labor operations, and insert rows into temporary table
    */
    do  {
      tokenPtr = strtok((char *)0, "\t");
      if(tokenPtr != (char *)0)  {
        if(strlen(tokenPtr) > 0)  {
          f_operation_num = atoi(tokenPtr);
          
          $ INSERT INTO ldltemp 
            VALUES (:f_id, :f_group_num, :f_operation_num, 
					:f_description) ;
          exitonerror("INSERT INTO ldltemp failed!", 
                      "hka_operation");
        }
      }
    } while(tokenPtr != (char *)0);
  }

  fclose(fpwgt);
  
  rval = 0 ;
  return(rval);  
}

int open_sql20_crs()
{
  static char *sql20[] = {
    "select id, group_num, operation_num, trim(description) from ldltemp ", 
    "order by id, group_num, operation_num  ",
    (char *)0
  } ;

  int sql20a;

  memset(stmt, 0x00, ONEK);
  for(sql20a=0; (char *)0 != sql20[sql20a]; sql20a++)
    strcat(stmt, sql20[sql20a]);

  $ PREPARE sql20_stmt FROM :stmt ;
  exitonerror("PREPARE sql20_stmt failed", stmt);

  $ DECLARE sql20_crs CURSOR FOR sql20_stmt ;
  exitonerror("DECLARE sql20_crs failed!", stmt);

  $ OPEN sql20_crs ;
  exitonerror("OPEN sql20_crs failed!", stmt);

  return 1;
}

int fetch_sql20_crs()
{
  $ FETCH sql20_crs
    INTO :f_id, :f_group_num, :f_operation_num, :f_description ;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql20_crs ;
    $ FREE sql20_crs ;
    return 0;
  }

  exitonerror("FETCH sql20_crs failed!",
              "See fetch_sql20_crs function");
  return 1;
}

int open_sql21_crs(int group_num, int operation_num)
{
  static char *sql21[] = {
    "select id, group_num, operation_num, trim(description) from ldltemp ", 
    "where group_num = %d ", 
    "and operation_num = %d ", 
    "order by id, group_num, operation_num  ",
    (char *)0
  } ;

  int sql21a;
  char sql21buff[ONEK];

  memset(stmt, 0x00, ONEK);
  memset(sql21buff, 0x00, ONEK);
  for(sql21a=0; (char *)0 != sql21[sql21a]; sql21a++)
    strcat(sql21buff, sql21[sql21a]);

  sprintf(stmt, sql21buff, group_num, operation_num);

  $ PREPARE sql21_stmt FROM :stmt ;
  exitonerror("PREPARE sql21_stmt failed", stmt);

  $ DECLARE sql21_crs CURSOR FOR sql21_stmt ;
  exitonerror("DECLARE sql21_crs failed!", stmt);

  $ OPEN sql21_crs ;
  exitonerror("OPEN sql21_crs failed!", stmt);

  return 1;
}

int fetch_sql21_crs()
{
  $ FETCH sql21_crs
    INTO :f_id, :f_group_num, :f_operation_num, :f_description ;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql21_crs ;
    $ FREE sql21_crs ;
    return 0;
  }

  exitonerror("FETCH sql21_crs failed!",
              "See fetch_sql21_crs function");
  return 1;
}

int open_sql22_crs()
{
  static char *sql22[] = {
    "select id, group_num, operation_num, trim(description) from ldlmods ", 
    "order by id, operation_num  ",
    (char *)0
  } ;

  int sql22a;

  memset(stmt, 0x00, ONEK);
  for(sql22a=0; (char *)0 != sql22[sql22a]; sql22a++)
    strcat(stmt, sql22[sql22a]);

  $ PREPARE sql22_stmt FROM :stmt ;
  exitonerror("PREPARE sql22_stmt failed", stmt);

  $ DECLARE sql22_crs CURSOR FOR sql22_stmt ;
  exitonerror("DECLARE sql22_crs failed!", stmt);

  $ OPEN sql22_crs ;
  exitonerror("OPEN sql22_crs failed!", stmt);

  return 1;
}

int fetch_sql22_crs()
{
  $ FETCH sql22_crs
    INTO :f_id, :f_group_num, :f_operation_num, :f_description;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql22_crs ;
    $ FREE sql22_crs ;
    return 0;
  }

  exitonerror("FETCH sql22_crs failed!",
              "See fetch_sql22_crs function");
  return 1;
}

int open_sql23_crs()
{
  static char *sql23[] = {
    "select publisher_num, group_num, operation_num, operation_txt ",
    "from hkalbroper ", 
    "order by publisher_num, group_num, operation_num ",
    (char *)0
  } ;

  int sql23a;

  memset(stmt, 0x00, ONEK);
  for(sql23a=0; (char *)0 != sql23[sql23a]; sql23a++)
    strcat(stmt, sql23[sql23a]);

  $ PREPARE sql23_stmt FROM :stmt ;
  exitonerror("PREPARE sql23_stmt failed", stmt);

  $ DECLARE sql23_crs CURSOR FOR sql23_stmt ;
  exitonerror("DECLARE sql23_crs failed!", stmt);

  $ OPEN sql23_crs ;
  exitonerror("OPEN sql23_crs failed!", stmt);

  return 1;
}

int fetch_sql23_crs()
{
  $ FETCH sql23_crs
    INTO :c_publisher_num, :c_group_num, :c_operation_num, :c_operation_txt ;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql23_crs ;
    $ FREE sql23_crs ;
    return 0;
  }

  exitonerror("FETCH sql23_crs failed!",
              "See fetch_sql23_crs function");
  return 1;
}

int open_sql24_crs()
{
  static char *sql24[] = {
    "select distinct t.us_verb, t.us_object, g.publisher_num, ",
	"g.group_num, o.operation_txt ",
    "from hkauslgm g ", 
	"inner join hkauslgmlnk l on g.uslgm_ser = l.uslgm_ser ",
	"inner join us_ustd t on l.ustd_ser = t.ustd_ser ", 
	"inner join lbr_operation o on (g.publisher_num = o.publisher_num and ",
	" g.group_num = o.group_num and g.operation_num = o.operation_num) ",
    (char *)0
  } ;

  int sql24a;

  memset(stmt, 0x00, ONEK);
  for(sql24a=0; (char *)0 != sql24[sql24a]; sql24a++)
    strcat(stmt, sql24[sql24a]);

  $ PREPARE sql24_stmt FROM :stmt ;
  exitonerror("PREPARE sql24_stmt failed", stmt);

  $ DECLARE sql24_crs CURSOR FOR sql24_stmt ;
  exitonerror("DECLARE sql24_crs failed!", stmt);

  $ OPEN sql24_crs ;
  exitonerror("OPEN sql24_crs failed!", stmt);

  return 1;
}

int fetch_sql24_crs()
{
  $ FETCH sql24_crs
    INTO :t_us_verb, :t_us_object, :g_publisher_num, :g_group_num, 
		:g_operation_txt ;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql24_crs ;
    $ FREE sql24_crs ;
    return 0;
  }

  exitonerror("FETCH sql24_crs failed!",
              "See fetch_sql24_crs function");
  return 1;
}

int open_sql25_crs()
{
  static char *sql25[] = {
    "select ustd_ser, uslgm_ser, order, lbr_flag ",
    "from hkauslgmlnk ", 
    "order by ustd_ser, uslgm_ser, order, lbr_flag ", 
    (char *)0
  } ;

  int sql25a;

  memset(stmt, 0x00, ONEK);
  for(sql25a=0; (char *)0 != sql25[sql25a]; sql25a++)
    strcat(stmt, sql25[sql25a]);

  $ PREPARE sql25_stmt FROM :stmt ;
  exitonerror("PREPARE sql25_stmt failed", stmt);

  $ DECLARE sql25_crs CURSOR FOR sql25_stmt ;
  exitonerror("DECLARE sql25_crs failed!", stmt);

  $ OPEN sql25_crs ;
  exitonerror("OPEN sql25_crs failed!", stmt);

  return 1;
}

int fetch_sql25_crs()
{
  $ FETCH sql25_crs
    INTO :e_ustd_ser, :e_uslgm_ser, :e_order, :e_lbr_flag;

  if(sqlca.sqlcode == 100) {
    $ CLOSE sql25_crs ;
    $ FREE sql25_crs ;
    return 0;
  }

  exitonerror("FETCH sql25_crs failed!",
              "See fetch_sql25_crs function");
  return 1;
}

int trim (char *text)
{
   int length = 0;

   length = strlen (text);

   while (length >= 0 && text[length] <= ' ') {
      text[length] = '\0';
      length--;
   }
   return (length);
}

void main(int argc,char **argv)
{
  int	havedata[10];
  int	ldl_id;

  /* open labor database 
  */
  if((char *)0 == getenv("LABOR_DB")) {
    fprintf(stderr,
        "Unable to open database! LABOR_DB environment variable missing\n");
    exit(1);
  } else {
    strcpy(labor_db, getenv("LABOR_DB"));
    $ DATABASE :labor_db ;
    exitonerror("Unable to open database!", "upd_tables");
  }

  $ CREATE TEMP TABLE hkalbroper
    (publisher_num integer, 
     group_num integer, 
     operation_num integer, 
     operation_txt char(32));
  exitonerror("CREATE TEMP TABLE hkalbroper failed!", "hka_operation");

  $ CREATE TEMP TABLE hkauslgm
    (uslgm_ser integer, 
     publisher_num integer, 
     group_num integer, 
     opertail_num integer, 
     operation_num integer, 
     combtail_num integer, 
     comb_num integer, 
     suboper_num integer);
  exitonerror("CREATE TEMP TABLE hkauslgm failed!", "hka_operation");

  $ CREATE TEMP TABLE hkauslgmlnk
    (ustd_ser integer, 
     uslgm_ser integer, 
     order integer, 
     lbr_flag char(1));
  exitonerror("CREATE TEMP TABLE hkauslgmlnk", "hka_operation");

  /* Process a LDL into a temporary table for report processing
  ** - build full file path
  ** - open file for read
  ** - create temporary table 
  ** - while able to read a line from LDL file, do
  ** -- extract description look-up id
  ** -- extract group number
  ** -- for each operation number extracted, do
  ** ---- insert into temporary database 
  **        values(description look-up id, group number, operation number)
  ** -- done
  ** - done
  ** - close file 
  */
  if(0 != buildtempldltbl()) {
    fprintf(stderr, "hka_operation():  Unable to continue!  Function \n");
    fprintf(stderr, "  buildtempldltbl() unable to build temporary   \n");
    fprintf(stderr, "  ldl lookup table!                             \n");
    exit(1);
  } 

  /* Find and delete labor operations (lbr_operation) not found in operation 
  ** map (lbr_oper_map_t).  SQL written by Dave H.
  **
  ** int     c_publisher_num;
  ** int     c_group_num;
  ** int     c_operation_num;
  ** char    c_operation_txt[33]
  */
  if(open_sql1_crs()) {
    memset(c_operation_txt, 0x00, 33);
    while(fetch_sql1_crs())
    {
      if(open_sql5_crs(c_publisher_num, c_group_num, c_operation_num)) {
        while(fetch_sql5_crs()) {

          /* list us_uslgm_lnk rows to be delete from us_uslgm_lnk
          ** with the us_uslgm_ser value found in the us_uslgm record
          **
          ** us_uslgm_lnk fields listed:
          ** ustd_ser
          ** uslgm_ser
          ** order
          ** lbr_flag (char(1))
          **
          */
          if(open_sql6_crs(c_uslgm_ser)) {
            us_uslgm_lnk_title = 0;
            while(fetch_sql6_crs()) {
              $ INSERT INTO hkauslgmlnk
                VALUES (:e_ustd_ser, :e_uslgm_ser, :e_order, :e_lbr_flag);
              exitonerror("INSERT INTO hkauslgmlnk failed!", "hka_operation");
            }
          }

#if defined( ARMED )
          $ DELETE FROM us_uslgm_lnk
            WHERE uslgm_ser = :c_uslgm_ser ;
  
          exitonerror("DELETE FROM us_uslgm_lnk failed", 
                      "sd_operation()");
#else
          fprintf(stderr, 
           "-- No deletion of us_uslgm_lnk ustd_ser: %d uslgm_ser: %d", 
           e_ustd_ser,e_uslgm_ser);
          fprintf(stderr, " order: %d lbr_flag: %c\n", e_order, e_lbr_flag);
#endif
  
        }

        /* list us_uslgm rows to be deleted from us_uslgm for the 
        ** publisher number, group number, and operation number 
        ** 
        ** us_lgm fields listed:
        ** uslgm_ser
        ** publisher_num        
        ** group_num            
        ** opertail_num         
        ** operation_num        
        ** combtail_num         
        ** comb_num             
        ** suboper_num          
        ** 
        */
        if(open_sql7_crs(c_publisher_num, c_group_num, c_operation_num)) {
          while(fetch_sql7_crs()) {
            $ INSERT INTO hkauslgm
              VALUES (:d_uslgm_ser, :d_publisher_num, :d_group_num,
                      :d_opertail_num, :d_operation_num, :d_combtail_num,
                      :d_comb_num, :d_suboper_num);
            exitonerror("INSERT INTO hkauslgm failed!", "hka_operation");
          }
        }

#if defined( ARMED )
        $ DELETE FROM us_uslgm
          WHERE publisher_num = :c_publisher_num
          AND group_num = :c_group_num
          AND operation_num = :c_operation_num ;
  
        exitonerror("DELETE FROM us_uslgm failed", 
                    "sd_operation()");
#else
        fprintf(stderr, 
         "- No us_uslgm row(s) deletion where pub: %d grp: %d oper_num: %d \n",
         c_publisher_num, c_group_num, c_operation_num);
#endif

      }
      
      /* Save 'to be deleted' operation information
      */
      $ INSERT INTO hkalbroper
        VALUES (:c_publisher_num, :c_group_num, :c_operation_num,
                :c_operation_txt);
      exitonerror("INSERT INTO hkalbroper failed!", "hka_operation");

#if defined( ARMED )
      sprintf(btext1, "Unable to delete %d %d %d %s|\n",
              c_publisher_num, c_group_num, c_operation_num, c_operation_txt);

      $ DELETE FROM lbr_operation
        WHERE publisher_num = :c_publisher_num
        AND group_num = :c_group_num
        AND operation_num = :c_operation_num ;
  
      exitonerror(btext1, "sd_operation");
#else
      fprintf(stderr,"No Operation Deletion: %d %d %d %s|\n",
              c_publisher_num, c_group_num, c_operation_num, c_operation_txt);
      fprintf(stderr,"-----\n");
#endif

      /* Record LDL entries that require modification for deleted operation
      ** number
      */
      if(open_sql21_crs(c_group_num, c_operation_num)) {
        while(fetch_sql21_crs()) {
          $ INSERT INTO ldlmods 
            VALUES (:f_id, :f_group_num, :f_operation_num, :f_description) ;
          exitonerror("INSERT INTO ldlmods failed!", 
                      "hka_operation");
        }
      }
    }

    /* Send to stdout labor guide operations deleted from operation 
    ** valid table (lbr_operation)
    */
    if(open_sql23_crs()) {
      ldl_id = 0 ;
      fprintf(stdout, "\n");
      fprintf(stdout, "                Labor Guide Operation Deletion List\n");
      fprintf(stdout, "----------------------------------------------------------------------\n");
      fprintf(stdout, "Pub   Grp   Op Num   Op Text\n");
      while(fetch_sql23_crs()) {
        ldl_id = 1 ;
        fprintf(stdout, " %2.0d    %2.0d     %4.0d   %s\n",
                c_publisher_num, c_group_num, c_operation_num,
                c_operation_txt);
      }
      if(ldl_id == 0) {
        fprintf(stdout,"No Deletions.\n\n");
      } else {
        fprintf(stdout, "\n\n");
      }
    }

    /* Send to stdout rows deleted (removed) from us_uslgm table 
    */
    if(open_sql24_crs()) {
      ldl_id = 0 ;
      fprintf(stdout, 
       "              SI+/Labor Map - Invalid Operation Links\n");
      fprintf(stdout, "                             (us_uslgm)\n");
      fprintf(stdout, 
   "----------------------------------------------------------------------\n");
		/*
      fprintf(stdout, 
      "Verb + Object + Pub + Grp + Operation\n");
		*/
      while(fetch_sql24_crs()) {
		trim(t_us_verb);
		trim(t_us_object);
		trim(g_operation_txt);
		/* 
        fprintf(stdout, "%s + %s + %4.0d  + %2.0d + %s\n", 
			t_us_verb, t_us_object, g_publisher_num, g_group_num, 
			g_operation_txt);
		*/
		fprintf(stdout, "     verb: %s\n", t_us_verb);
		fprintf(stdout, "   object: %s\n", t_us_object);
		fprintf(stdout, "      pub: %4.0d \n", g_publisher_num);
		fprintf(stdout, "    group: %2.0d \n", g_group_num);
		fprintf(stdout, "operation: %s\n", g_operation_txt);
		fprintf(stdout, "--------- \n");
         ldl_id = 1 ;
      }
      if(ldl_id == 0) {
        fprintf(stdout,"No Deletions.\n\n");
      } else {
        fprintf(stdout, "\n\n");
      }
    }

    /* Send to stdout rows deleted (removed) from us_uslgm_lnk table
    */
#if defined( DEBUG )
    if(open_sql25_crs()) {
      ldl_id = 0 ;
      fprintf(stdout, 
       "             Unique Services Labor Guide Map Link Deletion List\n");
      fprintf(stdout, 
       "                              (us_uslgm_lnk)\n");
      fprintf(stdout, 
       "----------------------------------------------------------------------\n");
      fprintf(stdout, 
       "                 ustd_ser  uslgm_ser  order  lbr_flag\n");
      while(fetch_sql25_crs()) {
        fprintf(stdout,
          "                   %4.0d      %4.0d      %4.0d     %c\n", 
          e_ustd_ser, e_uslgm_ser, e_order, e_lbr_flag);
        ldl_id = 1 ;
      }
      if(ldl_id == 0) {
        fprintf(stdout,"No Deletions.\n\n");
      } else {
        fprintf(stdout, "\n\n");
      }
    }
#endif

    /* Send to stdout LDL id's and list of operation numbers to remove
    */
    if(open_sql22_crs()) {
      ldl_id = 0;
      fprintf(stdout, 
       "       Labor Description Lookup Invalid Operation Links\n");
      fprintf(stdout, 
      "Description                                        Pub Grp Operation\n");
      fprintf(stdout, 
      "-------------------------------------------------- --- --- ---------\n");
      while(fetch_sql22_crs()) {
		trim(f_description);
		trim(g_operation_txt);
		fprintf(stdout, "%-50.50s  2  %2.0d %-32.32s \n", 
				f_description, f_group_num, g_operation_txt);
		ldl_id = 1 ;
      }
      if(ldl_id == 0) {
        fprintf(stdout, "No operation numbers to be deleted.\n");
      }
      fprintf(stdout, "\n");
    }
    fprintf(stdout,"\n");
  }

  /* exit stage left 
  */
  exit(0);
}
