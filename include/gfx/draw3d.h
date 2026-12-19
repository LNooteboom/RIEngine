#ifndef DRAW_3D_H
#define DRAW_3D_H

#include "draw.h"

#ifdef __cplusplus
extern "C" {
#endif

#define MODEL_FILE_VCOL		1
#define MODEL_FILE_ANIM		2
#define MODEL_FILE_SIG		"MES0"
#define MODEL_NAME_LEN		64

enum LightTypes {
	LIGHT_OFF,
	LIGHT_DIRECTIONAL,
	LIGHT_POINT,
	LIGHT_SPOT
};

struct ModelFileHeader {
	char sig[4];
	uint32_t nEntries;
};

struct ModelFileEntry {
	char name[MODEL_NAME_LEN];
	uint32_t flags;
	uint32_t nVertices;
	uint32_t nTriangles;
};

struct Model {
	struct HTEntry en;
	char name[MODEL_NAME_LEN];
	int flags;
	uint32_t nTriangles;
	uint32_t nVertices;
	uint32_t pitch;

	float *verts;
	uint32_t *indices;

	Vec3 aabbCenter;
	Vec3 aabbHalfExtent;

	void *d3dVerts;
	void *d3dIndices;

	unsigned int glVao;
	unsigned int glVbo;
	unsigned int glEbo;
};

struct Light {
	Vec pos;
	Vec dir;
	float r, g, b;
	float ambient, diffuse, specular;
	float range, spotAngle;
	enum LightTypes type;
	enum InterpModes interp, spotInterp;
};

int loadModelFile(const char *name);
void clearModels(void);
struct Model *getModel(const char *name);

void drawSetSkybox(const char *texture);

/*
 * Lights
 */
void clearLight(struct Light *l);

/* Draw a Model */
void drawModel3D(struct Model *m);

/* Returns true if this 3D model is in the frustum */
bool drawModelInFrustum(struct Model *m);

#ifdef __cplusplus
} // extern "C"
#endif

#endif